#!/usr/bin/env python3
import argparse,os,shutil,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--all',action='store_true');p.add_argument('--page',default='overview');a=p.parse_args()
output=ROOT/'docs/screenshots';output.mkdir(exist_ok=True)
failures=[]
for w,h,scale in ([(1280,720,1),(1920,1080,1),(2560,1600,1),(1280,720,1.5)] if a.all else [(1280,720,1)]):
 for page in (['initialization','desktop','launcher','overview','settings','notifications','greeter','lock'] if a.all else [a.page]):
  name=f'{page}-{w}x{h}-{scale}.png'
  with tempfile.TemporaryDirectory(prefix='magi-render-') as temporary:
   snapshot=Path(temporary)/'shell';shutil.copytree(ROOT/'shell',snapshot,ignore=shutil.ignore_patterns('__pycache__'))
   env=os.environ.copy()
   for key in ['WAYLAND_DISPLAY','HYPRLAND_INSTANCE_SIGNATURE','DISPLAY','DBUS_SESSION_BUS_ADDRESS']:env.pop(key,None)
   for key,part in [('XDG_CONFIG_HOME','config'),('XDG_DATA_HOME','data'),('XDG_STATE_HOME','state'),('XDG_CACHE_HOME','cache'),('XDG_RUNTIME_DIR','runtime')]:
    path=Path(temporary)/part;path.mkdir(mode=0o700);env[key]=str(path)
   env.update(QT_QPA_PLATFORM='offscreen',QT_QUICK_BACKEND='software',MAGI_FIXTURE='1',MAGI_TEST_PAGE=page,MAGI_TEST_WIDTH=str(w),MAGI_TEST_HEIGHT=str(h),MAGI_TEST_SCALE=str(scale),MAGI_TEST_OUTPUT=str(output/name))
   result=subprocess.run(['dbus-run-session','--','qs','--no-color','-p',str(snapshot/'harness.qml')],env=env,capture_output=True,text=True,timeout=20)
   log=result.stdout+result.stderr
   (output/name.replace('.png','.log')).write_text(log)
   if result.returncode or 'CAPTURED' not in log or any(x in log for x in ('Failed to load','ERROR','Error:','ReferenceError','TypeError','Cannot load font','Binding loop','Unable to assign','Invalid property assignment')):
    failures.append(name);print(log)
   else:print('PASS',name)
if failures:raise SystemExit('Failed: '+', '.join(failures))
