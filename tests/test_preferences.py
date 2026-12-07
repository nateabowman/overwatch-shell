import copy
import importlib.util
import json
import os
from pathlib import Path
import stat
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('preferences', Path(__file__).parents[1]/'shell/scripts/preferences.py')
p = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p)


class PreferencesTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.config = Path(self.temp.name)/'config'
        self.state = Path(self.temp.name)/'state'
        self.store = p.Store(self.config,self.state)

    def test_restart_and_private_files(self):
        value = copy.deepcopy(self.store.value)
        value['appearance']['stealth'] = True
        self.store.save(value)
        self.assertTrue(p.Store(self.config,self.state).value['appearance']['stealth'])
        self.assertEqual(stat.S_IMODE(self.store.path.stat().st_mode),0o600)
        self.assertEqual(stat.S_IMODE(self.store.path.parent.stat().st_mode),0o700)

    def test_migration(self):
        p.atomic_write(self.store.legacy,{'wallpaper':3,'soundLevel':2,'stealth':True,'backdropMode':'fixed'})
        loaded = p.Store(self.config,self.state)
        self.assertEqual(loaded.value['appearance']['wallpaper'],3)
        self.assertTrue(loaded.value['sound']['voice'])
        self.assertTrue(loaded.legacy.exists())
        self.assertTrue(loaded.path.exists())

    def test_classic_defaults_and_effect_restart(self):
        self.assertEqual(self.store.value['appearance']['atmosphere'],'Classic')
        self.assertEqual(self.store.value['sound']['level'],2)
        self.assertTrue(all(self.store.value['effects'].values()))
        self.store.request({'action':'set','section':'effects','key':'scanlines','value':False})
        self.assertFalse(p.Store(self.config,self.state).value['effects']['scanlines'])

    def test_v1_migration_preserves_user_choices(self):
        old={'version':1,'appearance':{'atmosphere':'Operational','stealth':True,'textScale':1.5},
             'sound':{'level':0,'volume':0.2,'voice':False},'panels':{'pins':['terminal']},
             'launcher':{'favorites':['editor'],'recents':['browser']},'monitors':{'DP-1':{'wallpaper':3}}}
        p.atomic_write(self.store.path,old)
        loaded=p.Store(self.config,self.state)
        self.assertEqual(loaded.value['version'],2)
        for section in old.keys()-{'version'}:
            for key,value in old[section].items(): self.assertEqual(loaded.value[section][key],value)
        self.assertFalse(any(loaded.value['effects'].values()))
        # Reading/migrating alone does not overwrite the old file.
        self.assertEqual(p.read_json(self.store.path),old)
        loaded.save(loaded.value)
        self.assertEqual(p.Store(self.config,self.state).value,loaded.value)

    def test_v1_cinematic_and_legacy_sound_migration(self):
        value=p.validate({'version':1,'appearance':{'atmosphere':'Cinematic'},'sound':{'level':2,'voice':True}})
        self.assertTrue(all(value['effects'].values()))
        self.assertEqual(p.validate({'version':1})['appearance']['atmosphere'],'Operational')
        p.atomic_write(self.store.legacy,{'soundLevel':0})
        migrated=p.Store(self.config,self.state)
        self.assertEqual(migrated.value['sound']['level'],0)
        self.assertFalse(migrated.value['sound']['voice'])
        self.assertEqual(migrated.value['appearance']['atmosphere'],'Classic')

    def test_effect_schema_rejection(self):
        for effects in [{'scanlines':'yes'},{'unknown':True}]:
            with self.assertRaises(ValueError): p.validate({'version':2,'effects':effects})

    def test_corruption_recovers_last_good(self):
        old = copy.deepcopy(self.store.value)
        old['appearance']['stealth'] = True
        self.store.save(old)
        new = copy.deepcopy(old)
        new['appearance']['stealth'] = False
        self.store.save(new)
        self.store.path.write_text('{broken')
        recovered = p.Store(self.config,self.state)
        self.assertTrue(recovered.value['appearance']['stealth'])
        self.assertIn('Recovered',recovered.message)
        self.assertEqual(self.store.path.read_text(),'{broken')

    def test_failed_replace_preserves_current(self):
        self.store.save(self.store.value)
        original = self.store.path.read_bytes()
        with patch.object(p.os,'replace',side_effect=PermissionError('denied')):
            with self.assertRaises(PermissionError): self.store.save(self.store.value)
        self.assertEqual(self.store.path.read_bytes(),original)
        self.assertFalse(list(self.store.path.parent.glob('.*')))

    def test_rejection(self):
        cases = [({'version':3}), ({'version':True}), ({'version':1,'credentials':{}}),
                 ({'version':1,'appearance':{'textScale':2}}),
                 ({'version':1,'motion':{'mode':'fast'}}),
                 ({'version':1,'sound':{'volume':float('nan')}}),
                 ({'version':1,'launcher':{'favorites':['x','x']}}),
                 ({'version':1,'idle':{'dimAfter':500}}),
                 ({'version':1,'monitors':{'DP-1':{'password':'secret'}}})]
        for value in cases:
            with self.subTest(value=value), self.assertRaises(ValueError): p.validate(value)

    def test_reset_export_import(self):
        self.store.request({'action':'set','section':'sound','key':'volume','value':0.2})
        export = Path(self.temp.name)/'export.json'
        self.store.request({'action':'export','path':str(export)})
        self.store.request({'action':'reset','section':'sound'})
        self.assertEqual(self.store.value['sound']['volume'],0.7)
        self.store.request({'action':'import','path':str(export)})
        self.assertEqual(self.store.value['sound']['volume'],0.2)
        self.assertNotIn('clipboard',json.loads(export.read_text()))

    def test_duplicate_keys_and_size_limit(self):
        bad = Path(self.temp.name)/'bad.json'
        bad.write_text('{"version":1,"version":1}')
        with self.assertRaises(ValueError): p.read_json(bad)
        bad.write_bytes(b' '*(p.MAX_BYTES+1))
        with self.assertRaises(ValueError): p.read_json(bad)

    def test_import_rejection_preserves_store(self):
        bad = Path(self.temp.name)/'bad.json'
        bad.write_text('{"version":1,"sound":{"volume":4}}')
        original = copy.deepcopy(self.store.value)
        with self.assertRaises(ValueError): self.store.request({'action':'import','path':str(bad)})
        self.assertEqual(self.store.value,original)


if __name__ == '__main__': unittest.main()
