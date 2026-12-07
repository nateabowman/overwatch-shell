#!/usr/bin/env python3
import json
from pathlib import Path
import re
import subprocess

result = {'brightness':[],'profiles':[],'profile':''}
for path in Path('/sys/class/backlight').glob('*'):
    try:
        maximum = int((path/'max_brightness').read_text())
        result['brightness'].append({'name':path.name,'value':int((path/'brightness').read_text())/maximum})
    except (OSError,ValueError,ZeroDivisionError): pass
try:
    output = subprocess.run(['powerprofilesctl','list'],capture_output=True,text=True,timeout=3)
    if output.returncode==0:
        for line in output.stdout.splitlines():
            match = re.match(r'\s*(\*?)\s*(power-saver|balanced|performance):',line)
            if match:
                result['profiles'].append(match[2])
                if match[1]: result['profile'] = match[2]
except (OSError,subprocess.TimeoutExpired): pass
print(json.dumps(result))
