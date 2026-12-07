#!/usr/bin/env python3
"""Clipboard operations and private, opt-in pins. Never exported with preferences."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

MAX_ITEM = 256*1024
MAX_PINS = 20


def run(arguments, data=None):
    try:
        result = subprocess.run(arguments,input=data,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=5)
    except FileNotFoundError as error:
        raise ValueError(arguments[0]+' is not installed') from error
    if result.returncode: raise ValueError(result.stderr.decode(errors='replace').strip() or arguments[0]+' failed')
    return result.stdout


class Clipboard:
    def __init__(self):
        data = Path(os.environ.get('XDG_DATA_HOME',str(Path.home()/'.local/share')))
        self.path = data/'overwatch/clipboard-pins.json'
        self.pins = []
        try:
            if self.path.stat().st_size > MAX_ITEM*MAX_PINS*2: raise ValueError('Pinned clipboard file is too large')
            pins = json.loads(self.path.read_text())
            if not isinstance(pins,list) or len(pins)>MAX_PINS: raise ValueError('Invalid pinned clipboard file')
            for item in pins:
                if not isinstance(item,dict) or set(item)!={'id','data','mime','name'}: raise ValueError('Invalid pinned entry')
                raw = base64.b64decode(item['data'],validate=True)
                if len(raw)>MAX_ITEM or item['id'] != 'pin:'+hashlib.sha256(raw).hexdigest(): raise ValueError('Invalid pinned entry')
            self.pins = pins
        except FileNotFoundError: pass

    def save(self):
        self.path.parent.mkdir(parents=True,mode=0o700,exist_ok=True)
        fd, name = tempfile.mkstemp(prefix='.clipboard-',dir=self.path.parent)
        try:
            with os.fdopen(fd,'w') as file:
                json.dump(self.pins,file); file.flush(); os.fsync(file.fileno())
            os.replace(name,self.path)
        finally:
            if os.path.exists(name): os.unlink(name)

    def decode(self, identifier):
        if identifier.startswith('pin:'):
            pin = next((entry for entry in self.pins if entry['id']==identifier),None)
            if not pin: raise ValueError('Pinned entry no longer exists')
            return base64.b64decode(pin['data'],validate=True)
        if not re.fullmatch(r'\d+',identifier): raise ValueError('Invalid clipboard identifier')
        raw = run(['cliphist','decode',identifier])
        if len(raw)>MAX_ITEM: raise ValueError('Preview and pins are limited to 256 KiB per item')
        return raw

    def metadata(self, identifier, raw):
        mime = 'image/png' if raw.startswith(b'\x89PNG\r\n\x1a\n') else 'image/jpeg' if raw.startswith(b'\xff\xd8\xff') else 'text/plain'
        text = raw.decode(errors='replace') if mime=='text/plain' else ''
        result = {'id':identifier,'name':text[:160] if text else mime+' ('+str(len(raw))+' bytes)', 'mime':mime, 'text':text[:8000], 'image':''}
        if mime.startswith('image/'):
            root = Path(os.environ.get('XDG_RUNTIME_DIR',tempfile.gettempdir()))/'overwatch-clipboard-preview'
            root.mkdir(mode=0o700,exist_ok=True)
            file = root/(hashlib.sha256(raw).hexdigest()+('.png' if mime=='image/png' else '.jpg'))
            fd = os.open(file,os.O_WRONLY|os.O_CREAT|os.O_TRUNC,0o600)
            with os.fdopen(fd,'wb') as stream: stream.write(raw)
            result['image'] = str(file)
            files = sorted(root.iterdir(),key=lambda item:item.stat().st_mtime,reverse=True)
            for stale in files[20:]: stale.unlink()
        return result

    def request(self, request):
        action = request['action']
        if action == 'list':
            pinned = [{'id':entry['id'],'name':entry['name'],'pinned':True} for entry in self.pins]
            try:
                rows = run(['cliphist','list']).decode(errors='replace').splitlines()[:60]
                entries = []
                for row in rows:
                    identifier, separator, text = row.partition('\t')
                    if separator and re.fullmatch(r'\d+',identifier): entries.append({'id':identifier,'name':text,'pinned':False})
                return {'ok':True,'entries':pinned+entries}
            except ValueError as error:
                return {'ok':True,'entries':pinned,'message':str(error)}
        identifier = str(request.get('id',''))
        if action == 'preview': return {'ok':True,'preview':self.metadata(identifier,self.decode(identifier))}
        if action == 'write':
            text = request.get('text')
            if not isinstance(text,str): raise ValueError('Clipboard text must be a string')
            raw = text.encode('utf-8')
            if not raw or len(raw)>MAX_ITEM: raise ValueError('Clipboard text must be between 1 byte and 256 KiB')
            run(['wl-copy','--type','text/plain;charset=utf-8'],raw)
        elif action == 'copy':
            raw = self.decode(identifier)
            mime = self.metadata(identifier,raw)['mime']
            run(['wl-copy','--type',mime],raw)
        elif action == 'pin':
            raw = self.decode(identifier)
            meta = self.metadata(identifier,raw)
            pin_id = 'pin:'+hashlib.sha256(raw).hexdigest()
            if not any(entry['id']==pin_id for entry in self.pins):
                if len(self.pins)>=MAX_PINS: raise ValueError('At most 20 clipboard items can be pinned')
                self.pins.insert(0,{'id':pin_id,'data':base64.b64encode(raw).decode(),'mime':meta['mime'],'name':meta['name']})
                self.save()
        elif action == 'delete':
            if identifier.startswith('pin:'):
                self.pins = [entry for entry in self.pins if entry['id']!=identifier]; self.save()
            else:
                if not re.fullmatch(r'\d+',identifier): raise ValueError('Invalid clipboard identifier')
                run(['cliphist','delete'],(identifier+'\t').encode())
        elif action == 'clear':
            if request.get('confirmed') is not True: raise ValueError('Clearing requires confirmation')
            run(['cliphist','wipe'])
            # Pins are deliberately kept: removing one requires individual deletion.
        else: raise ValueError('Unknown clipboard action')
        return {'ok':True,'message':'Done'}


def main():
    try: clipboard = Clipboard()
    except (OSError,ValueError) as error:
        print(json.dumps({'ok':False,'message':str(error)}),flush=True); return
    for line in sys.stdin:
        request = {}
        try:
            request = json.loads(line)
            response = clipboard.request(request)
            response['token'] = request.get('token')
            response['action'] = request.get('action')
        except (OSError,ValueError,KeyError,TypeError,subprocess.TimeoutExpired) as error:
            response = {'ok':False,'message':str(error),'action':request.get('action') if isinstance(request,dict) else ''}
        print(json.dumps(response),flush=True)


if __name__ == '__main__': main()
