#!/usr/bin/env python3
import subprocess
import sys
try:
    action=sys.argv[1]
    if action=='logout':
        try: active=subprocess.run(['uwsm','check','is-active'],capture_output=True).returncode==0
        except FileNotFoundError: active=False
        arguments=['uwsm','stop'] if active else ['hyprctl','dispatch','hl.dsp.exit()']
    elif action in ('suspend','reboot','poweroff'): arguments=['systemctl',action]
    else: raise ValueError('Invalid session action')
    result=subprocess.run(arguments,capture_output=True,text=True)
    if result.returncode: raise ValueError(result.stderr.strip() or 'Session operation failed')
except (ValueError,OSError,IndexError) as error: print(str(error),file=sys.stderr); raise SystemExit(1)
