#!/usr/bin/env python3
"""MAGI preference store. JSON-line protocol; no system mutations.

All writes use private temporary files, fsync and atomic replacement. Unknown
fields are rejected so imports cannot quietly persist secrets or clipboard data.
"""
import copy
import json
import math
import os
from pathlib import Path
import shutil
import sys
import tempfile

VERSION = 1
MAX_BYTES = 256 * 1024
DEFAULTS = {
 'appearance': {'textScale':1.0, 'layout':'compact'},
 'motion': {'mode':'full'}, 'sound': {'enabled':False, 'volume':0.25},
 'panels': {'expansive':False, 'monitors':[]},
 'launcher': {'favorites':[]},
 'notifications': {'quiet':False, 'criticalBypass':False, 'historyLimit':100},
 'idle': {'enabled':True, 'lockAfter':300, 'offAfter':360, 'sleepAfter':1200},
 'initialization': {'enabled':True}, 'stations': {'labels':{}}
}
ENUMS={'layout':('compact','wide'), 'mode':('full','reduced','disabled')}
RANGES={'textScale':(1,1.5), 'volume':(0,1), 'historyLimit':(0,500),
        'lockAfter':(30,86400), 'offAfter':(30,86400), 'sleepAfter':(30,86400)}

def check(key,value,default):
    if type(default) is float:
        valid=type(value) in (int,float) and math.isfinite(value)
    else: valid=type(value) is type(default)
    if not valid: raise ValueError('Invalid type for '+key)
    if key in ENUMS and value not in ENUMS[key]: raise ValueError('Invalid choice for '+key)
    if key in RANGES and not RANGES[key][0]<=value<=RANGES[key][1]: raise ValueError('Out of range: '+key)
    if isinstance(value,list):
        if len(value)>100 or any(type(v) is not str or not v or len(v)>256 for v in value) or len(set(value))!=len(value):
            raise ValueError('Invalid list: '+key)
    if key=='labels':
        if len(value)>100 or any(not k.lstrip('-').isdigit() or not -999<=int(k)<=999 or int(k)==0 or type(v) is not str or len(v)>48 for k,v in value.items()):
            raise ValueError('Invalid station labels')

def validate(value):
    if type(value) is not dict or type(value.get('version')) is not int or value['version']!=VERSION:
        raise ValueError('Unsupported or missing preferences version')
    if set(value)-set(DEFAULTS)-{'version'}: raise ValueError('Unknown sections')
    result={'version':VERSION, **copy.deepcopy(DEFAULTS)}
    for section,defaults in DEFAULTS.items():
        incoming=value.get(section,{})
        if type(incoming) is not dict or set(incoming)-set(defaults): raise ValueError('Invalid section: '+section)
        for key,item in incoming.items():
            check(key,item,defaults[key]);result[section][key]=copy.deepcopy(item)
    idle=result['idle']
    if not idle['lockAfter']<=idle['offAfter']<=idle['sleepAfter']: raise ValueError('Idle timeouts must follow lock ≤ off ≤ suspend')
    return result


def read_json(path):
    with path.open('rb') as file:
        data = file.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise ValueError('Preferences exceed size limit')
    def pairs(items):
        result = {}
        for key, value in items:
            if key in result:
                raise ValueError('Duplicate JSON key: ' + key)
            result[key] = value
        return result
    return json.loads(data, object_pairs_hook=pairs)


def atomic_write(path, data):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    raw = json.dumps(data, ensure_ascii=False, allow_nan=False, indent=2).encode() + b'\n'
    if len(raw) > MAX_BYTES:
        raise ValueError('Preferences exceed size limit')
    fd, temp = tempfile.mkstemp(prefix='.'+path.name, dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as file:
            file.write(raw)
            file.flush()
            os.fsync(file.fileno())
        os.replace(temp,path)
        directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


class Store:
    def __init__(self, config=None, state=None):
        home = Path.home()
        self.path = Path(config or os.environ.get('XDG_CONFIG_HOME', home/'.config'))/'magi/preferences.json'
        self.backup = self.path.with_suffix('.last-good.json')
        self.legacy = Path(state or os.environ.get('XDG_STATE_HOME', home/'.local/state'))/'magi/state.json'
        self.value = {'version': VERSION, **copy.deepcopy(DEFAULTS)}
        self.message = ''
        self.load()

    def load(self):
        failures = []
        for path in (self.path, self.backup):
            try:
                self.value = validate(read_json(path))
                if path == self.backup:
                    self.message = 'Recovered last-good preferences; original file retained until next save'
                return
            except FileNotFoundError:
                continue
            except (OSError,ValueError) as error:
                failures.append(str(error))
        if failures:
            self.message = 'Using defaults: ' + '; '.join(failures)

    def save(self, value):
        value = validate(value)
        # Retain the last validated version. Never copy a corrupt file to backup.
        try:
            previous = validate(read_json(self.path))
        except (OSError, ValueError):
            previous = self.value
        atomic_write(self.backup,previous)
        atomic_write(self.path,value)
        self.value = value
        self.message = ''
        return value

    def request(self, request):
        action = request.get('action')
        if action == 'load': pass
        elif action == 'save': self.save(request['value'])
        elif action == 'set':
            candidate = copy.deepcopy(self.value)
            section, key = request['section'], request['key']
            if section not in DEFAULTS or key not in DEFAULTS[section]:
                raise ValueError('Unknown preference')
            candidate[section][key] = request['value']
            self.save(candidate)
        elif action == 'reset':
            candidate = copy.deepcopy(self.value)
            section = request['section']
            if section not in DEFAULTS: raise ValueError('Unknown section')
            candidate[section] = copy.deepcopy(DEFAULTS[section])
            self.save(candidate)
        elif action == 'import':
            path = Path(request['path'])
            if not path.is_absolute(): raise ValueError('Import path must be absolute')
            self.save(validate(read_json(path)))
        elif action == 'export':
            path = Path(request['path'])
            if not path.is_absolute(): raise ValueError('Export path must be absolute')
            if path in (self.path, self.backup, self.legacy): raise ValueError('Export must use a separate file')
            atomic_write(path,self.value)
        elif action == 'diagnostics':
            names = ['qs','hyprctl','python3','jq','nmcli','bluetoothctl','brightnessctl','wpctl',
                     'wl-copy','wl-paste','cliphist','grim','slurp','swash','wf-recorder',
                     'fd','find','powerprofilesctl','pw-play','nmtui','pavucontrol']
            return {'ok':True, 'tools':{name:bool(shutil.which(name)) for name in names}, 'path':str(self.path)}
        else: raise ValueError('Unknown action')
        return {'ok':True, 'value':self.value, 'message':self.message, 'path':str(self.path)}


def main():
    store = Store()
    for line in sys.stdin:
        try:
            if len(line.encode()) > MAX_BYTES: raise ValueError('Request exceeds size limit')
            request = json.loads(line)
            response = store.request(request)
        except (OSError,ValueError,KeyError,TypeError) as error:
            response = {'ok':False, 'kind':'io' if isinstance(error,OSError) else 'validation', 'message':str(error)}
        print(json.dumps(response, allow_nan=False),flush=True)


if __name__ == '__main__':
    main()
