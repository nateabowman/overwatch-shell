#!/usr/bin/env python3
"""Observed NetworkManager operations. Credentials arrive on stdin only.

Personal Wi-Fi authentication uses a private, temporary passwd file and a
not-saved PSK flag. Enterprise configuration belongs to a native NM editor.
"""
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile
import uuid

child = None
secret_path = None
activation_uuid = None
created_uuid = None

def cleanup(signum=None,frame=None):
    global activation_uuid, created_uuid
    if child and child.poll() is None: child.kill()
    if secret_path:
        try: Path(secret_path).unlink()
        except FileNotFoundError: pass
    if signum and activation_uuid:
        # Cancel only the selected activation; never disconnect another profile.
        try:
            subprocess.run(['nmcli','connection','down','uuid',activation_uuid],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=3)
            if created_uuid: subprocess.run(['nmcli','connection','delete','uuid',created_uuid],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=3)
        except (OSError,subprocess.TimeoutExpired): pass
    activation_uuid=None; created_uuid=None
    if signum: raise SystemExit(0)

signal.signal(signal.SIGTERM,cleanup)
signal.signal(signal.SIGINT,cleanup)


def run(args):
    global child
    child = subprocess.Popen(['nmcli',*args],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    try: output,error = child.communicate(timeout=25)
    except subprocess.TimeoutExpired:
        child.kill(); child.communicate(); raise ValueError('Network operation timed out; retry or open NetworkManager')
    if child.returncode: raise ValueError(error.decode(errors='replace').strip() or 'NetworkManager rejected the operation')
    return output.decode(errors='replace').strip()


def fields(line):
    result = []; value = ''; escaped = False
    for char in line:
        if escaped: value += char; escaped = False
        elif char == '\\': escaped = True
        elif char == ':': result.append(value); value = ''
        else: value += char
    result.append(value)
    return result


def request(data):
    global secret_path, activation_uuid, created_uuid
    action = data['action']
    if action == 'query':
        wifi = run(['-t','-f','WIFI','general']) == 'enabled'
        networks = []
        for line in run(['-t','-e','yes','-f','IN-USE,SSID,SIGNAL,SECURITY,DEVICE','device','wifi','list','--rescan','no']).splitlines():
            values = fields(line)
            if len(values)!=5 or not values[1]: continue
            active,ssid,quality,security,device = values
            if not any(n['ssid']==ssid and n['device']==device for n in networks):
                networks.append({'ssid':ssid,'signal':int(quality or 0),'security':security,'secure':bool(security and security!='--'),'device':device,'inUse':active=='*'})
        saved = []
        for line in run(['-t','-e','yes','-f','NAME,UUID,TYPE','connection','show']).splitlines():
            values = fields(line)
            if len(values)==3 and values[2] in ('802-11-wireless','wifi'): saved.append({'name':values[0],'uuid':values[1]})
        return {'ok':True,'wifiOn':wifi,'networks':sorted(networks,key=lambda n:(not n['inUse'],-n['signal']))[:40],'saved':saved}
    if action == 'radio': run(['radio','wifi','on' if data['enabled'] else 'off'])
    elif action == 'scan': run(['device','wifi','rescan'])
    elif action == 'disconnect':
        device = data['device']
        if not re.fullmatch(r'[A-Za-z0-9_.:-]+',device): raise ValueError('Invalid device')
        run(['device','disconnect',device])
    elif action == 'saved':
        identifier = data['uuid']
        if not re.fullmatch(r'[a-fA-F0-9-]{36}',identifier): raise ValueError('Invalid connection UUID')
        activation_uuid=identifier
        run(['connection','up','uuid',identifier])
        activation_uuid=None
    elif action == 'connect':
        ssid = data['ssid']; device = data['device']; security = data.get('security','')
        if not isinstance(ssid,str) or not ssid or len(ssid.encode())>32 or '\0' in ssid: raise ValueError('Invalid SSID')
        if not re.fullmatch(r'[A-Za-z0-9_.:-]+',device): raise ValueError('Invalid device')
        if 'WEP' in security: raise ValueError('Legacy WEP authentication requires the native NetworkManager editor')
        if '802.1X' in security or 'EAP' in security: raise ValueError('Enterprise Wi-Fi requires the native NetworkManager editor')
        password = data.get('password','')
        if security and security!='--':
            if not password or '\n' in password or '\r' in password: raise ValueError('Enter the Wi-Fi password')
            identifier = str(uuid.uuid4())
            created_uuid=identifier; activation_uuid=identifier
            key = 'sae' if 'WPA3' in security and 'WPA2' not in security else 'wpa-psk'
            run(['connection','add','type','wifi','ifname',device,'con-name','OVERWATCH '+ssid,'ssid',ssid,
                 'connection.uuid',identifier,'connection.autoconnect','no','wifi-sec.key-mgmt',key,'wifi-sec.psk-flags','2'])
            folder = os.environ.get('XDG_RUNTIME_DIR',tempfile.gettempdir())
            fd,secret_path = tempfile.mkstemp(prefix='overwatch-nm-',dir=folder)
            with os.fdopen(fd,'w') as file: file.write('802-11-wireless-security.psk:'+password+'\n')
            try: run(['--passwd-file',secret_path,'connection','up','uuid',identifier])
            except Exception:
                # Remove only the new, unsuccessful OVERWATCH-owned profile.
                try: run(['connection','delete','uuid',identifier])
                except (ValueError,OSError): pass
                raise
            finally: cleanup()
        else:
            identifier=str(uuid.uuid4()); created_uuid=identifier; activation_uuid=identifier
            run(['connection','add','type','wifi','ifname',device,'con-name','OVERWATCH '+ssid,'ssid',ssid,'connection.uuid',identifier,'connection.autoconnect','no'])
            try:
                run(['connection','up','uuid',identifier])
                activation_uuid=None
                run(['connection','modify','uuid',identifier,'connection.autoconnect','yes'])
            except Exception:
                try: run(['connection','delete','uuid',identifier])
                except (ValueError,OSError): pass
                raise
    else: raise ValueError('Unknown network action')
    return {'ok':True,'message':'NetworkManager completed the operation'}


if __name__ == '__main__':
    try:
        data = json.loads(sys.stdin.readline(65536))
        print(json.dumps(request(data)))
    except (ValueError,KeyError,TypeError,OSError) as error:
        print(json.dumps({'ok':False,'message':str(error)}))
    finally: cleanup()
