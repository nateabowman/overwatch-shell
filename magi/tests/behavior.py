#!/usr/bin/env python3
import os,shutil,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='magi-behavior-') as tmp:
 snapshot=Path(tmp)/'shell';shutil.copytree(ROOT/'shell',snapshot,ignore=shutil.ignore_patterns('__pycache__'))
 env=os.environ.copy()
 for name in ('DISPLAY','WAYLAND_DISPLAY','HYPRLAND_INSTANCE_SIGNATURE','DBUS_SESSION_BUS_ADDRESS'):env.pop(name,None)
 for name in ('CONFIG','DATA','STATE','CACHE','RUNTIME'):
  directory=Path(tmp)/name;directory.mkdir(mode=0o700);env['XDG_'+name+('_DIR' if name=='RUNTIME' else '_HOME')]=str(directory)
 env.update(QT_QPA_PLATFORM='offscreen',QT_QUICK_BACKEND='software',MAGI_FIXTURE='1')
 result=subprocess.run(['dbus-run-session','--','qs','--no-color','-p',str(snapshot/'behavior-tests.qml')],env=env,text=True,capture_output=True,timeout=15)
 log=result.stdout+result.stderr
 (ROOT/'docs/behavior-results.txt').write_text(log)
 print(log)
 if result.returncode or 'ASSERT FAILED' in log or 'BEHAVIOR COMPLETE 17' not in log or 'ERROR' in log:raise SystemExit(1)
