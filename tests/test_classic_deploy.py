import contextlib
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('deploy_classic',ROOT/'tools/deploy_classic.py')
d=importlib.util.module_from_spec(spec); spec.loader.exec_module(d)


class ClassicDeploymentTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.base=Path(self.temp.name); self.config=self.base/'config'; self.state=self.base/'state'
        self.repo=self.base/'repo'; scripts=self.repo/'shell/scripts'; scripts.mkdir(parents=True)
        shutil.copy2(ROOT/'shell/scripts/preferences.py',scripts/'preferences.py')
        (scripts/'owctl').write_text('#!/bin/sh\n# Routes Hyprland\necho new\n')
        self.installed=self.config/'quickshell/overwatch/scripts/owctl'; self.installed.parent.mkdir(parents=True)
        self.bridge='# WARDOGS live routing bridge\nif [ -f marker ]; then\n    exec wdctl "$@"\nfi\n'
        self.original='#!/bin/sh\n'+self.bridge+'# Routes Hyprland\necho old\n'
        self.installed.write_text(self.original)
        pref=self.config/'overwatch/preferences.json'; pref.parent.mkdir()
        pref.write_text(json.dumps({'version':1,'appearance':{'wallpaper':7,'stealth':True,'textScale':1.5},'sound':{'volume':0.2},'launcher':{'favorites':['editor']}}))
        self.rootpatch=patch.object(d,'ROOT',self.repo); self.rootpatch.start(); self.addCleanup(self.rootpatch.stop)
        self.env=patch.dict(os.environ,{'XDG_CONFIG_HOME':str(self.config),'XDG_STATE_HOME':str(self.state)}); self.env.start(); self.addCleanup(self.env.stop)

    def apply(self):
        with patch('sys.argv',['deploy_classic','--apply']),contextlib.redirect_stdout(io.StringIO()):
            d.main()
        return next((self.state/'overwatch/backups').iterdir())

    def test_review_preserves_bridge_and_choices_without_writing(self):
        changes=d.plan(self.config,self.state)
        self.assertEqual(self.installed.read_text(),self.original)
        shell=next(c for c in changes if c['path']==self.installed)
        self.assertIn(self.bridge,shell['after'].decode())
        pref=next(c for c in changes if c['path'].name=='preferences.json')
        value=json.loads(pref['after'])
        self.assertEqual(value['appearance']['wallpaper'],7)
        self.assertEqual(value['appearance']['textScale'],1.5)
        self.assertEqual(value['sound']['volume'],0.2)
        self.assertEqual(value['launcher']['favorites'],['editor'])
        self.assertEqual(value['appearance']['atmosphere'],'Classic')
        self.assertFalse(value['appearance']['stealth'])

    def test_apply_idempotent_and_rollback(self):
        folder=self.apply()
        self.assertIn(self.bridge,self.installed.read_text())
        self.assertEqual(d.plan(self.config,self.state),[])
        with contextlib.redirect_stdout(io.StringIO()): self.assertEqual(d.rollback(folder),0)
        self.assertEqual(self.installed.read_text(),self.original)
        self.assertFalse((self.installed.parent/'preferences.py').exists())
        self.assertEqual(json.loads((self.config/'overwatch/preferences.json').read_text())['version'],1)

    def test_rollback_preserves_later_edits(self):
        folder=self.apply(); self.installed.write_text('later user edit')
        with contextlib.redirect_stdout(io.StringIO()): self.assertEqual(d.rollback(folder),1)
        self.assertEqual(self.installed.read_text(),'later user edit')

    def test_partial_failure_restores_completed_writes(self):
        original_replace=d.replace; failed=False
        def fail_once(path,data,mode=0o600):
            nonlocal failed
            if path==self.installed.parent/'preferences.py' and not failed:
                failed=True; raise OSError('fixture write failure')
            return original_replace(path,data,mode)
        with patch.object(d,'replace',side_effect=fail_once),self.assertRaises(OSError): self.apply()
        self.assertEqual(self.installed.read_text(),self.original)
        self.assertEqual(json.loads((self.config/'overwatch/preferences.json').read_text())['version'],1)

    def test_dedicated_profile_preserves_private_bus_startup(self):
        source=ROOT/'shell/scripts/owctl'
        shutil.copy2(source,self.repo/'shell/scripts/owctl')
        dedicated=source.read_text().replace('#!/usr/bin/env bash\n','#!/usr/bin/env bash\n# This dedicated profile always starts OVERWATCH.\n',1).replace('mode=$(cat "$state" 2>/dev/null || echo overwatch)','mode=overwatch')
        dedicated='\n'.join(line for line in dedicated.split('\n') if 'hyprpolkitagent.service' not in line)
        self.installed.write_text(dedicated)
        hypr=self.repo/'hypr'; hypr.mkdir()
        (hypr/'autostart.lua').write_text('hl.on("hyprland.start", function()\n    hl.exec_cmd("~/.config/quickshell/overwatch/scripts/owctl start")\nend)\n')
        installed_autostart=self.config/'hypr/overwatch/autostart.lua'; installed_autostart.parent.mkdir(parents=True)
        installed_autostart.write_text('hl.on("hyprland.start", function()\n    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")\n    hl.exec_cmd("hyprctl setcursor HL2 32")\nend)\n')
        changes=d.plan(self.config,self.state,True)
        self.assertFalse(any(c['path']==self.installed for c in changes))
        lua=next(c['after'].decode() for c in changes if c['path']==installed_autostart)
        self.assertIn(str(self.config/'quickshell/overwatch/scripts/owctl'),lua)
        self.assertIn('/usr/lib/hyprpolkitagent/hyprpolkitagent',lua)
        self.assertIn('hyprctl setcursor HL2 32',lua)

    def test_explicit_route_selection_is_backed_up_and_reversible(self):
        marker=self.state/'wardogs/live-routing'; marker.parent.mkdir(parents=True); marker.write_text('wardogs\n')
        selector=self.state/'overwatch/shell'; selector.parent.mkdir(); selector.write_text('noctalia\n')
        with patch('sys.argv',['deploy_classic','--apply','--select-overwatch']),contextlib.redirect_stdout(io.StringIO()): d.main()
        self.assertFalse(marker.exists()); self.assertEqual(selector.read_text(),'overwatch\n')
        folder=next((self.state/'overwatch/backups').iterdir())
        with contextlib.redirect_stdout(io.StringIO()): self.assertEqual(d.rollback(folder),0)
        self.assertEqual(marker.read_text(),'wardogs\n'); self.assertEqual(selector.read_text(),'noctalia\n')
