import copy,importlib.util,json,os,stat,subprocess,sys,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'shell/scripts'))
import preferences as prefs
import telemetry
import action

def load_installer():
 spec=importlib.util.spec_from_file_location('installer',ROOT/'scripts/install.py');module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module);return module
installer=load_installer()

class Preferences(unittest.TestCase):
 def candidate(self):return {'version':1,**copy.deepcopy(prefs.DEFAULTS)}
 def test_default_safe(self):
  value=prefs.validate({'version':1});self.assertFalse(value['sound']['enabled']);self.assertFalse(value['notifications']['criticalBypass'])
 def test_invalid_candidates(self):
  for section,key,value in [('appearance','textScale',float('nan')),('appearance','textScale',1.51),('sound','enabled',1),('motion','mode','cinematic'),('launcher','favorites',['a','a']),('idle','lockAfter',True),('stations','labels',{'--1':'Oops'}),('stations','labels',{'0':'Oops'})]:
   with self.subTest(key=key,value=value):
    data=self.candidate();data[section][key]=value
    with self.assertRaises(ValueError):prefs.validate(data)
 def test_invalid_idle_order(self):
  data=self.candidate();data['idle']['lockAfter']=500
  with self.assertRaises(ValueError):prefs.validate(data)
 def test_unknown_and_version(self):
  for data in [{'version':2},{'version':True},{'version':1,'unknown':{}},{'version':1,'sound':{'secret':'bad'}}]:
   with self.assertRaises(ValueError):prefs.validate(data)
 def test_station_ids(self):self.assertEqual(prefs.validate({'version':1,'stations':{'labels':{'3':'Engineering','-7':'Special'}}})['stations']['labels']['3'],'Engineering')
 def test_save_recovery(self):
  with tempfile.TemporaryDirectory() as tmp:
   store=prefs.Store(tmp,tmp);store.save(self.candidate());modified=self.candidate();modified['appearance']['textScale']=1.5;store.save(modified)
   self.assertEqual(stat.S_IMODE(store.path.stat().st_mode),0o600)
   store.path.write_text('{broken');recovered=prefs.Store(tmp,tmp)
   self.assertIn('Recovered',recovered.message);self.assertEqual(recovered.value['appearance']['textScale'],1)
   self.assertEqual(store.path.read_text(),'{broken')
 def test_atomic_failure_preserves_original(self):
  with tempfile.TemporaryDirectory() as tmp:
   path=Path(tmp)/'file';path.write_text('original')
   with patch.object(prefs.os,'replace',side_effect=OSError('failure')):
    with self.assertRaises(OSError):prefs.atomic_write(path,{'x':1})
   self.assertEqual(path.read_text(),'original');self.assertEqual(list(Path(tmp).iterdir()),[path])
 def test_gpu_sysfs(self):
  with tempfile.TemporaryDirectory() as tmp:
   device=Path(tmp)/'class/drm/card0/device';(device/'hwmon/hwmon0').mkdir(parents=True);(device/'gpu_busy_percent').write_text('42');(device/'hwmon/hwmon0/temp1_input').write_text('55000')
   sampler=telemetry.Sampler(tmp,tmp)
   with patch.object(telemetry.shutil,'which',return_value=None):
    reading=sampler.expensive()['gpu'];self.assertTrue(reading['available']);self.assertEqual(reading['value'][0]['temperature'],55)
 def test_duplicate_and_size(self):
  with tempfile.TemporaryDirectory() as tmp:
   path=Path(tmp)/'file';path.write_text('{"version":1,"version":1}')
   with self.assertRaises(ValueError):prefs.read_json(path)
   path.write_bytes(b' '* (prefs.MAX_BYTES+1))
   with self.assertRaises(ValueError):prefs.read_json(path)
 def test_protocol_failure_recovers(self):
  with tempfile.TemporaryDirectory() as tmp:
   env={**os.environ,'XDG_CONFIG_HOME':tmp,'XDG_STATE_HOME':tmp}
   p=subprocess.run([sys.executable,str(ROOT/'shell/scripts/preferences.py')],input='{}\n{"action":"load"}\n',text=True,capture_output=True,env=env)
   lines=[json.loads(x) for x in p.stdout.splitlines()];self.assertFalse(lines[0]['ok']);self.assertTrue(lines[1]['ok'])

class Telemetry(unittest.TestCase):
 def test_cpu_guest_not_double_counted(self):self.assertEqual(telemetry.cpu_ticks('cpu 10 0 10 80 10 0 0 0 99 99\n'),(110,90))
 def test_memory(self):self.assertEqual(telemetry.memory('MemTotal: 1000 kB\nMemAvailable: 400 kB\n'),{'total':1024000,'used':614400})
 def test_missing_reading(self):
  r=telemetry.reading(lambda:(_ for _ in ()).throw(OSError('Missing')))
  self.assertFalse(r['available']);self.assertIsNone(r['value']);self.assertIn('Missing',r['error']);self.assertGreater(r['observedAt'],0)
 def test_warmup_and_reset(self):
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp);(p/'stat').write_text('cpu 10 0 10 80 0 0 0 0\n');sampler=telemetry.Sampler(tmp,tmp)
   self.assertFalse(sampler.compute()['cpu']['available']);(p/'stat').write_text('cpu 20 0 20 160 0 0 0 0\n')
   self.assertEqual(sampler.compute()['cpu']['value']['percent'],20)
   self.assertFalse(sampler.compute()['cpu']['available'])
 def test_subprocess_timeout(self):
  with patch.object(telemetry.subprocess,'run',side_effect=subprocess.TimeoutExpired('test',1)):
   self.assertFalse(telemetry.reading(lambda:telemetry.run(['test']))['available'])
 def test_network_rates(self):
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp)/'class/net/eth0/statistics';p.mkdir(parents=True);(p/'rx_bytes').write_text('100');(p/'tx_bytes').write_text('50')
   sampler=telemetry.Sampler(tmp,tmp)
   links=json.dumps([{'ifname':'eth0','operstate':'UP','addr_info':[{'local':'192.0.2.1'}]}])
   with patch.object(telemetry,'run',return_value=links),patch.object(telemetry.time,'monotonic',side_effect=[1,3]):
    first=sampler.connectivity()['interfaces']['value'][0];self.assertIsNone(first['rxPerSecond'])
    (p/'rx_bytes').write_text('300');(p/'tx_bytes').write_text('150');second=sampler.connectivity()['interfaces']['value'][0]
    self.assertEqual(second['rxPerSecond'],100);self.assertNotIn('internet',second)

class Actions(unittest.TestCase):
 def test_argv(self):self.assertEqual(action.command(['move','0xab','3']),['hyprctl','dispatch','hl.dsp.window.move({ workspace = 3, follow = false, window = "address:0xab" })'])
 def test_reject_injection(self):
  for args in [['move','0xab','0'],['focus','0xab;touch x'],['workspace','$(id)'],['brightness','100%'],['suspend'],['close'],['poweroff','extra']]:
   with self.assertRaises(ValueError):action.command(args)
 def test_sleep_guard_fixture_blocks(self):
  result=subprocess.run([sys.executable,str(ROOT/'shell/scripts/sleep_guard.py')],env={**os.environ,'MAGI_FIXTURE':'1'},capture_output=True,text=True)
  self.assertNotEqual(result.returncode,0);self.assertIn('blocked',result.stdout)
 def test_fixture_blocks_mutation(self):
  result=subprocess.run([sys.executable,str(ROOT/'shell/scripts/action.py'),'reboot'],env={**os.environ,'MAGI_FIXTURE':'1'},capture_output=True,text=True)
  self.assertNotEqual(result.returncode,0);self.assertIn('blocked',result.stderr)

class Installation(unittest.TestCase):
 def env(self,tmp):return {**os.environ,'XDG_CONFIG_HOME':tmp+'/config','XDG_DATA_HOME':tmp+'/data','XDG_STATE_HOME':tmp+'/state'}
 def cli(self,tmp,*args):return subprocess.run([sys.executable,str(ROOT/'scripts/install.py'),*args,'--bin-dir',tmp+'/bin'],env=self.env(tmp),capture_output=True,text=True)
 def test_twice_uninstall(self):
  with tempfile.TemporaryDirectory() as tmp:
   for _ in range(2):self.assertEqual(self.cli(tmp,'install').returncode,0)
   self.assertTrue((Path(tmp)/'data/magi/shell/shell.qml').exists())
   self.assertEqual(self.cli(tmp,'uninstall').returncode,0);self.assertFalse((Path(tmp)/'bin/magictl').exists())
 def test_dry_run(self):
  with tempfile.TemporaryDirectory() as tmp:
   self.assertEqual(self.cli(tmp,'install','--dry-run').returncode,0);self.assertEqual(list(Path(tmp).iterdir()),[])
 def test_preserve_edits(self):
  with tempfile.TemporaryDirectory() as tmp:
   self.assertEqual(self.cli(tmp,'install').returncode,0);file=Path(tmp)/'data/magi/shell/shell.qml';file.write_text('later edit')
   self.assertNotEqual(self.cli(tmp,'install').returncode,0)
   self.assertEqual(self.cli(tmp,'uninstall').returncode,0);self.assertEqual(file.read_text(),'later edit')
 def test_wire_conflict(self):
  with tempfile.TemporaryDirectory() as tmp:
   file=Path(tmp)/'config/hypr/hyprland.lua';file.parent.mkdir(parents=True);file.write_text('exec-once = qs -c overwatch\n')
   result=self.cli(tmp,'install','--wire');self.assertNotEqual(result.returncode,0);self.assertIn('Conflicting',result.stderr);self.assertFalse((Path(tmp)/'data').exists())
 def test_wire_restore(self):
  with tempfile.TemporaryDirectory() as tmp:
   file=Path(tmp)/'config/hypr/hyprland.lua';file.parent.mkdir(parents=True);file.write_text('# original\n')
   self.assertEqual(self.cli(tmp,'install','--wire').returncode,0);self.assertEqual(self.cli(tmp,'install','--wire').returncode,0)
   self.assertEqual(self.cli(tmp,'uninstall').returncode,0);self.assertEqual(file.read_text(),'# original\n')
 def test_transaction_failure_restores(self):
  with tempfile.TemporaryDirectory() as tmp:
   path=Path(tmp)/'owned';path.write_text('original');manifest=Path(tmp)/'manifest'
   real_write=installer.write
   def fail_manifest(dest,raw,mode=0o644):
    if dest==manifest:raise OSError('Simulated manifest failure')
    return real_write(dest,raw,mode)
   with patch.object(installer,'write',side_effect=fail_manifest):
    with self.assertRaises(OSError):installer.install(manifest,[],[(path,b'changed',0o644)],False)
   self.assertEqual(path.read_text(),'original');self.assertFalse(manifest.exists())
 def test_root_integrations(self):
  for kind in ('greetd','plymouth'):
   with tempfile.TemporaryDirectory() as tmp:
    file=Path(tmp)/('etc/greetd/config.toml' if kind=='greetd' else 'etc/plymouth/plymouthd.conf');file.parent.mkdir(parents=True);file.write_text('previous system config')
    for operation in ('install','install','rollback'):
     result=self.cli(tmp,operation,'--kind',kind,'--system-root',tmp);self.assertEqual(result.returncode,0,result.stderr)
    self.assertEqual(file.read_text(),'previous system config')

if __name__=='__main__':unittest.main()
