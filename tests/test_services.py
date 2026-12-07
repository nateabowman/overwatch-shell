import importlib.util
import json
import os
from pathlib import Path
import sys
import subprocess
import signal
import selectors
import tempfile
import unittest
from unittest.mock import Mock,patch

SCRIPTS=Path(__file__).resolve().parents[1]/'shell/scripts'
sys.path.insert(0,str(SCRIPTS))

def module(name):
    spec=importlib.util.spec_from_file_location(name.replace('-','_'),SCRIPTS/(name+'.py'))
    value=importlib.util.module_from_spec(spec); spec.loader.exec_module(value); return value

windows=module('window-ops'); network=module('network'); displays=module('displays'); clipboard=module('clipboard'); history=module('notification-history'); files=module('file-search'); recording=module('recording')


class GeometryTests(unittest.TestCase):
    def test_mixed_scale_reserved_area(self):
        self.assertEqual(windows.area({'x':0,'y':0,'width':2560,'height':1600,'scale':1.6,'reserved':[0,34,0,40]}),[0,34,1600,926])
    def test_rotated_monitor(self):
        self.assertEqual(windows.area({'x':0,'y':0,'width':1920,'height':1080,'scale':1,'transform':1}),[0,0,1080,1920])
    def test_removed_monitor_clamp(self):
        self.assertEqual(windows.clamp([2000,100,1600,900],[0,34,1280,646]),[0,34,1280,646])
    def test_snap_layout_bounds(self):
        bounds=[0,34,1600,926]
        for zone in ['left','right','tl','tr','bl','br','center']:
            box=windows.snap_box(bounds,zone)
            self.assertEqual(windows.clamp(box,bounds),box)
        with self.assertRaises(ValueError): windows.snap_box(bounds,'bad')


class WindowOperationTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.env=patch.dict(os.environ,{'XDG_RUNTIME_DIR':self.temp.name,'XDG_STATE_HOME':self.temp.name}); self.env.start(); self.addCleanup(self.env.stop)
        self.clients=[{'address':'0x1','mapped':True,'class':'terminal','at':[20,60],'size':[500,400],'floating':True,'fullscreen':0,'workspace':{'name':'1'},'monitor':0,'focusHistoryID':0},
                      {'address':'0x2','mapped':True,'class':'terminal','at':[100,100],'size':[500,400],'floating':True,'fullscreen':0,'workspace':{'name':'1'},'monitor':0,'focusHistoryID':1}]
        self.monitors=[{'id':0,'name':'test','x':0,'y':0,'width':1600,'height':1000,'scale':1,'reserved':[0,34,0,40],'focused':True}]
        def call(*args):
            if args[:2]==('clients','-j'): return json.dumps(self.clients)
            if args[:2]==('monitors','-j'): return json.dumps(self.monitors)
            if args[:2]==('activeworkspace','-j'): return json.dumps({'name':'2'})
            return 'ok'
        self.mock=patch.object(windows,'call',side_effect=call); self.calls=self.mock.start(); self.addCleanup(self.mock.stop)
        self.manager=windows.Windows()
    def test_minimize_preserves_metadata_and_focuses_previous(self):
        self.manager.execute('minimize','0x1')
        saved=json.loads(self.manager.path.read_text())
        self.assertEqual(saved['0x1']['restore']['workspace'],'1')
        mutations=[args[0][1] for args in self.calls.call_args_list if args[0][0]=='dispatch']
        self.assertIn('special:minimized',mutations[0]); self.assertIn('address:0x2',mutations[1])
    def test_invalid_address_and_workspace(self):
        with self.assertRaises(ValueError): self.manager.execute('close',"0x1' }); exit()")
        with self.assertRaises(ValueError): self.manager.execute('workspace','0x1','1; exit()')
        self.assertFalse(any(args[0][0]=='dispatch' for args in self.calls.call_args_list))
    def test_restore_after_monitor_removal_clamps_geometry(self):
        self.clients[0]['workspace']['name']='special:minimized'; self.clients[0]['monitor']=99
        self.manager.saved['0x1']={'restore':{'box':[2000,100,1600,900],'workspace':'1','monitor':99,'floating':True}}
        self.manager.execute('restore','0x1')
        expressions=' '.join(str(call) for call in self.calls.call_args_list)
        self.assertIn('x = 0',expressions)
        self.assertIn('x = 1600',expressions)
        self.assertNotIn('special:minimized',str(self.manager.saved))
    def test_closed_window_rejected(self):
        with self.assertRaises(ValueError): self.manager.execute('focus','0xdead')
    def test_maximize_toggle_restores(self):
        self.manager.execute('maximize','0x1')
        self.assertIn('maximize',self.manager.saved['0x1'])
        self.manager.execute('maximize','0x1')
        self.assertNotIn('maximize',self.manager.saved['0x1'])
        expressions=[args[0][1] for args in self.calls.call_args_list if args[0][0]=='dispatch']
        self.assertTrue(any('x = 500, y = 400' in item for item in expressions))


class NetworkTests(unittest.TestCase):
    def test_escaped_ssid(self):
        self.assertEqual(network.fields(r'*:Cafe\:west:80:WPA2:wlan0'),['*','Cafe:west','80','WPA2','wlan0'])
    def test_password_only_in_private_temporary_file(self):
        with tempfile.TemporaryDirectory() as folder,patch.dict(os.environ,{'XDG_RUNTIME_DIR':folder}):
            calls=[]
            def command(args):
                calls.append(args)
                if '--passwd-file' in args:
                    file=Path(args[1]); self.assertEqual(file.stat().st_mode&0o777,0o600)
                    self.assertIn('private-password',file.read_text())
                return ''
            with patch.object(network,'run',side_effect=command):
                network.request({'action':'connect','ssid':"Cafe ' $()",'device':'wlan0','security':'WPA2','password':'private-password'})
            self.assertFalse(any('private-password' in arg for call in calls for arg in call))
            self.assertFalse(list(Path(folder).iterdir()))
            self.assertIn('2',calls[0])
    def test_failed_authentication_removes_owned_profile_and_secret(self):
        with tempfile.TemporaryDirectory() as folder,patch.dict(os.environ,{'XDG_RUNTIME_DIR':folder}):
            calls=[]
            def command(args):
                calls.append(args)
                if '--passwd-file' in args: raise ValueError('Authentication failed')
                return ''
            with patch.object(network,'run',side_effect=command),self.assertRaises(ValueError):
                network.request({'action':'connect','ssid':'Private','device':'wlan0','security':'WPA2','password':'private-password'})
            self.assertEqual(calls[-1][:3],['connection','delete','uuid'])
            self.assertFalse(list(Path(folder).iterdir()))
    def test_cancel_targets_only_owned_activation(self):
        network.activation_uuid='00000000-0000-0000-0000-000000000001'; network.created_uuid=network.activation_uuid
        with patch.object(network.subprocess,'run') as command,self.assertRaises(SystemExit): network.cleanup(signal.SIGTERM)
        self.assertEqual(command.call_args_list[0][0][0],['nmcli','connection','down','uuid','00000000-0000-0000-0000-000000000001'])
        self.assertEqual(command.call_args_list[1][0][0][:3],['nmcli','connection','delete'])
        self.assertIsNone(network.activation_uuid)
    def test_open_connection_uses_addressable_owned_profile(self):
        with patch.object(network,'run',return_value='') as command:
            network.request({'action':'connect','ssid':'Open','device':'wlan0','security':'--'})
        self.assertEqual(command.call_args_list[0][0][0][:3],['connection','add','type'])
        self.assertEqual(command.call_args_list[1][0][0][:3],['connection','up','uuid'])
        network.cleanup()
    def test_enterprise_handoff_and_bad_device(self):
        for data in [{'action':'connect','ssid':'Enterprise','device':'wlan0','security':'WPA2 802.1X','password':'x'}, {'action':'disconnect','device':'wlan0;reboot'}]:
            with patch.object(network,'run') as run,self.assertRaises(ValueError): network.request(data)
            run.assert_not_called()


class DisplayTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.env=patch.dict(os.environ,{key:self.temp.name+'/'+key for key in ['XDG_CONFIG_HOME','XDG_STATE_HOME','XDG_RUNTIME_DIR']}); self.env.start(); self.addCleanup(self.env.stop)
        self.monitor={'id':0,'name':'test','x':0,'y':0,'width':1600,'height':1000,'scale':1,'refreshRate':60,'availableModes':['1600x1000@60']}
        self.run=patch.object(displays,'run',side_effect=lambda args:json.dumps([self.monitor]) if args[:2]==['monitors','-j'] else 'ok'); self.calls=self.run.start(); self.addCleanup(self.run.stop)
        self.spawn=patch.object(displays.subprocess,'Popen'); self.spawn.start(); self.addCleanup(self.spawn.stop)
        self.manager=displays.Displays()
    def test_trial_confirmation_only_writes_owned_snippet(self):
        with patch.object(displays.time,'time',return_value=100): self.manager.request({'action':'apply','output':'test','mode':'1600x1000@60','scale':1.25})
        self.assertTrue(self.manager.pending.exists()); self.assertFalse(self.manager.snippet.exists())
        with patch.object(displays.time,'time',return_value=110): self.manager.request({'action':'confirm'})
        self.assertFalse(self.manager.pending.exists()); self.assertTrue(self.manager.snippet.read_text().startswith(displays.HEADER))
    def test_expired_trial_reverts_without_qml(self):
        with patch.object(displays.time,'time',return_value=100): self.manager.request({'action':'apply','output':'test','mode':'1600x1000@60','scale':1.25})
        with patch.object(displays.time,'time',return_value=116): displays.watchdog(str(self.manager.pending))
        self.assertFalse(self.manager.pending.exists()); self.assertFalse(self.manager.snippet.exists())
        self.assertIn('scale = 1',self.calls.call_args[0][0][1])
    def test_unrecognized_snippet_not_overwritten(self):
        self.manager.snippet.parent.mkdir(parents=True); self.manager.snippet.write_text('-- User content')
        with self.assertRaises(ValueError): self.manager.save()
        self.assertEqual(self.manager.snippet.read_text(),'-- User content')
    def test_scale_change_preserves_current_mode(self):
        self.manager.request({'action':'apply','output':'test','mode':'current','scale':1.5})
        candidate=displays.read_json(self.manager.pending)['new']
        self.assertEqual(candidate['mode'],'1600x1000@60')
        self.assertEqual(candidate['scale'],1.5)
    def test_invalid_mode_has_no_mutation(self):
        with self.assertRaises(ValueError): self.manager.request({'action':'apply','output':'test','mode':'garbage','scale':1})
        self.assertFalse(any(call[0][0][0]=='eval' for call in self.calls.call_args_list))


class ClipboardTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.env=patch.dict(os.environ,{'XDG_DATA_HOME':self.temp.name,'XDG_RUNTIME_DIR':self.temp.name}); self.env.start(); self.addCleanup(self.env.stop)
        self.store=clipboard.Clipboard()
    def test_pin_restart_copy_delete(self):
        with patch.object(clipboard,'run',return_value=b' private content\n'):
            self.store.request({'action':'pin','id':'42'})
        reloaded=clipboard.Clipboard(); self.assertEqual(len(reloaded.pins),1)
        self.assertEqual(reloaded.path.stat().st_mode&0o777,0o600)
        with patch.object(clipboard,'run',return_value=b'') as run:
            reloaded.request({'action':'copy','id':reloaded.pins[0]['id']})
            self.assertEqual(run.call_args[0][1],b' private content\n')
        reloaded.request({'action':'delete','id':reloaded.pins[0]['id']})
        self.assertFalse(clipboard.Clipboard().pins)
    def test_clear_requires_confirmation_and_keeps_pins(self):
        with patch.object(clipboard,'run') as run,self.assertRaises(ValueError): self.store.request({'action':'clear'})
        run.assert_not_called()
    def test_invalid_id_does_not_execute(self):
        with patch.object(clipboard,'run') as run,self.assertRaises(ValueError): self.store.decode('1;reboot')
        run.assert_not_called()
    def test_text_copy_preserves_unicode_and_rejects_invalid_input(self):
        with patch.object(clipboard,'run',return_value=b'') as run:
            self.store.request({'action':'write','text':'  λ🙂\n'})
            run.assert_called_once_with(['wl-copy','--type','text/plain;charset=utf-8'],'  λ🙂\n'.encode())
        for text in ('',None,'x'*(clipboard.MAX_ITEM+1)):
            with patch.object(clipboard,'run') as run,self.assertRaises(ValueError):
                self.store.request({'action':'write','text':text})
            run.assert_not_called()


class HistoryTests(unittest.TestCase):
    def test_action_objects_rejected(self):
        entry={'id':'1','appName':'App','summary':'Title','body':'Body','urgency':1,'timestamp':1,'actions':[]}
        with self.assertRaises(ValueError): history.validate([entry])
    def test_bounded_private_restart_snapshots(self):
        entries=[{'id':str(i),'appName':'App','summary':'Title','body':'x'*8000,'urgency':1,'timestamp':i} for i in range(100)]
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'history.json'; saved=history.save(path,entries)
            self.assertLess(path.stat().st_size,256*1024); self.assertEqual(history.validate(json.loads(path.read_text())),saved)
            self.assertEqual(path.stat().st_mode&0o777,0o600)


if __name__=='__main__': unittest.main()


class FileSearchTests(unittest.TestCase):
    def test_literal_find_fallback_and_bounds(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            (root/'literal[?]*.txt').write_text('')
            (root/'ordinary.txt').write_text('')
            with patch.object(files.shutil,'which',return_value=None):
                self.assertEqual(files.search('[?]*',[folder]),[str(root/'literal[?]*.txt')])
                for i in range(70): (root/('match-'+str(i))).write_text('')
                self.assertEqual(len(files.search('match',[folder])),60)
    def test_invalid_query_and_relative_folders(self):
        with self.assertRaises(ValueError): files.search('x'*121,[])
        self.assertEqual(files.search('name',['relative']),[])


class RecordingTests(unittest.TestCase):
    def test_arguments_preserve_spaces_and_reject_overwrite(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'with spaces'/'capture.mp4'
            self.assertEqual(recording.arguments(str(path),'eDP-2'),['wf-recorder','-o','eDP-2','-f',str(path)])
            path.write_text('existing')
            with self.assertRaises(ValueError): recording.arguments(str(path),'eDP-2')
            self.assertEqual(path.read_text(),'existing')
    def test_invalid_target_has_no_filesystem_mutation(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'missing/capture.mp4'
            with self.assertRaises(ValueError): recording.arguments(str(path),'screen;reboot')
            self.assertFalse(path.parent.exists())
            with self.assertRaises(ValueError): recording.arguments('relative.mp4','eDP-2')


class RecorderStopTests(unittest.TestCase):
    def test_owned_recorder_finishes_on_interrupt(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder); target=root/'capture.mp4'; fake=root/'wf-recorder'
            fake.write_text('#!'+sys.executable+'\nimport sys,signal,time\nfrom pathlib import Path\np=Path(sys.argv[-1]); p.write_bytes(b"started")\ndef stop(sig,frame):\n p.write_bytes(p.read_bytes()+b" stopped"); raise SystemExit(0)\nsignal.signal(signal.SIGINT,stop)\nprint("READY",flush=True)\nwhile True: time.sleep(.1)\n'); fake.chmod(0o700)
            process=subprocess.Popen([sys.executable,str(SCRIPTS/'recording.py'),str(target),'fixture-monitor'],stdout=subprocess.PIPE,stderr=subprocess.PIPE,env={**os.environ,'PATH':folder})
            try:
                with selectors.DefaultSelector() as poll:
                    poll.register(process.stdout,selectors.EVENT_READ)
                    self.assertTrue(poll.select(3),'Recorder fixture did not start')
                    self.assertEqual(process.stdout.readline(),b'READY\n')
                process.send_signal(signal.SIGINT)
                output,error=process.communicate(timeout=3)
                self.assertEqual(process.returncode,0,error)
                self.assertEqual(target.read_bytes(),b'started stopped')
            finally:
                if process.poll() is None: process.kill(); process.communicate()
