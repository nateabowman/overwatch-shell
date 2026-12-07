#!/usr/bin/env python3
"""Bounded notification snapshots. Action objects are never serialized."""
import json
import math
import os
from pathlib import Path
import sys
from preferences import atomic_write

MAX_BYTES = 2*1024*1024
KEYS = {'id','appName','summary','body','urgency','timestamp'}


def validate(value):
    if not isinstance(value,list) or len(value)>500: raise ValueError('History must contain at most 500 entries')
    result=[]
    for item in value:
        if not isinstance(item,dict) or set(item)!=KEYS: raise ValueError('Invalid history snapshot')
        if any(not isinstance(item[key],str) for key in ('id','appName','summary','body')): raise ValueError('Invalid history text')
        if len(item['id'])>128 or len(item['appName'])>256 or len(item['summary'])>1024 or len(item['body'])>8000: raise ValueError('History entry exceeds bounds')
        if type(item['timestamp']) not in (int,float) or not math.isfinite(item['timestamp']) or item['timestamp']<0 or type(item['urgency']) is not int or not 0<=item['urgency']<=2: raise ValueError('Invalid history metadata')
        result.append(item)
    return result


def save(path,value):
    # Preferences atomic_write enforces 256 KiB; keep history within that bound too.
    bounded=validate(value)
    while len(json.dumps(bounded).encode())>240*1024: bounded.pop()
    atomic_write(path,bounded)
    return bounded


if __name__=='__main__':
    path=Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))/'overwatch/notification-history.json'
    for line in sys.stdin:
        try:
            data=json.loads(line)
            if data['action']=='load':
                try:
                    if path.stat().st_size>MAX_BYTES: raise ValueError('History exceeds size limit')
                    entries=validate(json.loads(path.read_text()))
                except FileNotFoundError: entries=[]
                print(json.dumps({'ok':True,'action':'load','entries':entries}),flush=True)
            elif data['action']=='save': print(json.dumps({'ok':True,'action':'save','entries':save(path,data['entries'])}),flush=True)
            else: raise ValueError('Unknown history action')
        except (OSError,ValueError,KeyError,TypeError) as error: print(json.dumps({'ok':False,'message':str(error)}),flush=True)
