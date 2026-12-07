#!/usr/bin/env python3
"""Bounded opt-in filename search with fd/find, and child cancellation."""
import json
import os
from pathlib import Path
import shutil
import signal
import selectors
import time
import subprocess
import sys

child = None

def cancel(signum, frame):
    if child and child.poll() is None: child.kill()
    raise SystemExit(0)

signal.signal(signal.SIGTERM,cancel)
signal.signal(signal.SIGINT,cancel)


def search(query, folders):
    global child
    if not query or len(query) > 120 or len(folders) > 20: raise ValueError('Search requires 1–120 characters and at most 20 folders')
    # Quote glob metacharacters so the query is always a literal substring.
    pattern = '*' + ''.join({'*':'[*]','?':'[?]','[':'[[]',']':'[]]'}.get(c,c) for c in query) + '*'
    result = []; deadline=time.monotonic()+3
    for folder in folders:
        if time.monotonic()>=deadline: break
        root = Path(folder)
        if not root.is_absolute() or not root.is_dir(): continue
        fd = shutil.which('fd') or shutil.which('fdfind')
        command = [fd,'--type','f','--max-results','60','--print0','--absolute-path','--glob','--ignore-case','--',pattern,str(root)] if fd else ['find',str(root),'-maxdepth','8','-type','f','-iname',pattern,'-print0']
        child = subprocess.Popen(command,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
        selector=selectors.DefaultSelector(); selector.register(child.stdout,selectors.EVENT_READ)
        output=b''
        try:
            while time.monotonic()<deadline and len(output)<1024*1024 and output.count(b'\0')<60:
                if not selector.select(.1):
                    if child.poll() is not None: break
                    continue
                chunk=os.read(child.stdout.fileno(),8192)
                if not chunk: break
                output+=chunk
        finally:
            selector.close()
            if child.poll() is None: child.kill()
            child.wait()
            child.stdout.close()
        paths = output.decode(errors='replace').split('\0')[:-1]
        for path in paths:
            if path and path not in result: result.append(path)
            if len(result) >= 60: return result
    return result


if __name__ == '__main__':
    try:
        request = json.loads(sys.argv[1])
        print(json.dumps({'ok':True,'paths':search(request['query'],request['folders'])}))
    except (ValueError,KeyError,OSError) as error:
        print(json.dumps({'ok':False,'message':str(error)}))
