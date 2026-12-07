#!/usr/bin/env python3
"""logind delay inhibitor; locks on external suspend and session Lock requests."""
import json,os,subprocess,sys,time
from pathlib import Path

def report(event,**data):print(json.dumps({'event':event,**data}),flush=True)

def main():
 if os.environ.get('MAGI_FIXTURE')=='1': report('error',error='Fixture: sleep guard blocked');return 1
 try:
  import dbus
  from dbus.mainloop.glib import DBusGMainLoop
  from gi.repository import GLib
  DBusGMainLoop(set_as_default=True)
  bus=dbus.SystemBus();manager=dbus.Interface(bus.get_object('org.freedesktop.login1','/org/freedesktop/login1'),'org.freedesktop.login1.Manager')
  ctl=Path(__file__).resolve().parents[2]/'scripts/magictl'
  state={'fd':None,'deadline':0}
  def invoke(action):
   p=subprocess.run([sys.executable,str(ctl),action],capture_output=True,text=True,timeout=0.5)
   if p.returncode:raise RuntimeError(p.stderr.strip() or 'MAGI IPC failed')
   return p.stdout.strip()
  def release():
   if state['fd'] is not None:os.close(state['fd']);state['fd']=None
  def acquire():
   release();state['fd']=manager.Inhibit('sleep','MAGI','Lock before sleep','delay').take()
  def poll():
   try:
    status=json.loads(invoke('status'))
    if status.get('secure'):release();report('secured');return False
   except Exception:pass
   if time.monotonic()>state['deadline']:
    report('error',error='External suspend lock confirmation timed out; logind may proceed at its delay limit');release();return False
   return True
  def prepare(sleeping):
   if sleeping:
    try:invoke('lock');state['deadline']=time.monotonic()+4;GLib.timeout_add(50,poll)
    except Exception as e:report('error',error=str(e));release()
   else:
    try:acquire();report('ready')
    except Exception as e:report('error',error=str(e))
  def session_lock():
   try:invoke('lock')
   except Exception as e:report('error',error=str(e))
  bus.add_signal_receiver(prepare,signal_name='PrepareForSleep',dbus_interface='org.freedesktop.login1.Manager')
  try:
   session=str(manager.GetSessionByPID(os.getpid()))
   bus.add_signal_receiver(session_lock,signal_name='Lock',dbus_interface='org.freedesktop.login1.Session',path=session)
  except dbus.DBusException as e:report('error',error='Session lock signal unavailable: '+str(e))
  acquire();report('ready');GLib.MainLoop().run()
 except Exception as e:report('error',error=str(e));return 1
 return 0
if __name__=='__main__':sys.exit(main())
