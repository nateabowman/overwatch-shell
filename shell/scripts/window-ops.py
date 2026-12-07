#!/usr/bin/env python3
"""Validated Hyprland Lua dispatches with private restore metadata."""
import json
import fcntl
import os
from pathlib import Path
import re
import subprocess
import sys
from preferences import atomic_write, read_json


def call(*args):
    result = subprocess.run(['hyprctl',*args],capture_output=True,text=True,timeout=5)
    if result.returncode: raise ValueError(result.stderr.strip() or result.stdout.strip() or 'Hyprland operation failed')
    return result.stdout.strip()


def area(monitor, bar=0):
    scale = monitor['scale']
    width,height = monitor['width'],monitor['height']
    if monitor.get('transform',0) in (1,3,5,7): width,height = height,width
    left,top,right,bottom = monitor.get('reserved',[0,0,0,0])
    return [monitor['x']+left,monitor['y']+top+bar,max(1,int(width/scale)-left-right),max(1,int(height/scale)-top-bottom-bar)]


def clamp(box, bounds):
    x,y,width,height = box; ax,ay,aw,ah = bounds
    width = max(1,min(width,aw)); height = max(1,min(height,ah))
    return [max(ax,min(x,ax+aw-width)),max(ay,min(y,ay+ah-height)),width,height]


def snap_box(bounds, zone):
    x,y,width,height = bounds; gap = 6
    x += gap; y += gap; width = max(1,width-2*gap); height = max(1,height-2*gap)
    half_w = max(1,(width-gap)//2); half_h = max(1,(height-gap)//2)
    boxes = {'left':[x,y,half_w,height],'right':[x+half_w+gap,y,half_w,height],
             'tl':[x,y,half_w,half_h],'tr':[x+half_w+gap,y,half_w,half_h],
             'bl':[x,y+half_h+gap,half_w,half_h],'br':[x+half_w+gap,y+half_h+gap,half_w,half_h]}
    if zone=='center':
        w,h = max(1,int(width*.62)),max(1,int(height*.72))
        return [x+(width-w)//2,y+(height-h)//2,w,h]
    if zone not in boxes: raise ValueError('Invalid snap layout')
    return boxes[zone]


class Windows:
    def __init__(self):
        self.clients = json.loads(call('clients','-j'))
        self.monitors = json.loads(call('monitors','-j'))
        if not self.monitors: raise ValueError('No monitors available')
        runtime = Path(os.environ.get('XDG_RUNTIME_DIR') or '/tmp/overwatch-'+str(os.getuid()))
        self.path = runtime/'overwatch/windows.json'
        try: self.saved = read_json(self.path)
        except (OSError,ValueError): self.saved = {}
        self.saved = {key:value for key,value in self.saved.items() if any(c['address']==key for c in self.clients)}

    def window(self, address):
        if not re.fullmatch(r'0x[0-9a-fA-F]{1,16}',address): raise ValueError('Invalid window address')
        client = next((c for c in self.clients if c['address']==address and c.get('mapped')),None)
        if not client: raise ValueError('Window no longer exists')
        return client

    def dispatch(self, expression): call('dispatch',expression)

    def monitor(self, client):
        return next((m for m in self.monitors if m['id']==client['monitor']),next((m for m in self.monitors if m.get('focused')),self.monitors[0]))

    def bar(self, client):
        path = Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))/'overwatch/titlebars'
        try:
            height = int(path.read_text()); pattern = (Path(__file__).parents[1]/'nobar.txt').read_text().strip()
            return 0 if re.search(pattern,client.get('class','')) else max(0,min(64,height))
        except (OSError,ValueError,re.error): return 0

    def expression(self, operation, client, **args):
        fields = [key+' = '+(json.dumps(value,ensure_ascii=False) if isinstance(value,str) else str(value).lower()) for key,value in args.items()]
        fields.append('window = '+json.dumps('address:'+client['address']))
        self.dispatch('hl.dsp.window.'+operation+'({ '+', '.join(fields)+' })')

    def focus(self, client):
        self.dispatch('hl.dsp.focus({ window = '+json.dumps('address:'+client['address'])+' })')
        self.expression('bring_to_top',client)

    def box(self, client): return client['at']+client['size']

    def geometry(self, client, box):
        x,y,width,height = box
        self.expression('float',client,action='enable')
        self.expression('resize',client,x=int(width),y=int(height))
        self.expression('move',client,x=int(x),y=int(y))
        self.focus(client)

    def unfull(self, client):
        if client.get('fullscreen'):
            args = {'mode':1} if client['fullscreen']==1 else {}
            self.expression('fullscreen',client,**args)

    def minimize(self, client):
        if client['workspace']['name']=='special:minimized': return
        self.saved.setdefault(client['address'],{})['restore'] = {'box':self.box(client),'workspace':client['workspace']['name'],'monitor':client['monitor'],'floating':client['floating']}
        atomic_write(self.path,self.saved)
        self.expression('move',client,workspace='special:minimized',follow=False)
        others = [c for c in self.clients if c['address']!=client['address'] and c.get('mapped') and c['workspace']['name']==client['workspace']['name']]
        if client.get('focusHistoryID')==0 and others:
            self.focus(min(others,key=lambda c:c.get('focusHistoryID',9999) if c.get('focusHistoryID',-1)>=0 else 9999))

    def restore(self, client):
        workspace = json.loads(call('activeworkspace','-j'))['name']
        self.expression('move',client,workspace=workspace,follow=False)
        metadata = self.saved.setdefault(client['address'],{}).pop('restore',None)
        if metadata and metadata.get('floating'):
            monitor = next((m for m in self.monitors if m.get('focused')),self.monitor(client))
            box=clamp(metadata['box'],area(monitor,self.bar(client)))
            self.geometry(client,box)
            client['at']=box[:2]; client['size']=box[2:]; client['monitor']=monitor['id']
        client['workspace']={'name':workspace}
        self.focus(client)
        atomic_write(self.path,self.saved)

    def execute(self, action, address, argument=''):
        client = self.window(address)
        if action=='minimize': self.minimize(client)
        elif action=='restore': self.restore(client)
        elif action=='focus':
            if client['workspace']['name']=='special:minimized': self.restore(client)
            else: self.focus(client)
        elif action=='toggle':
            if client['workspace']['name']=='special:minimized': self.restore(client)
            elif client.get('focusHistoryID')==0: self.minimize(client)
            else: self.focus(client)
        elif action=='close': self.expression('close',client)
        elif action in ('maximize','snap'):
            if client['workspace']['name']=='special:minimized': self.restore(client)
            self.unfull(client)
            bounds = area(self.monitor(client),self.bar(client))
            record = self.saved.setdefault(address,{})
            if action=='maximize' and 'maximize' in record:
                metadata = record.pop('maximize')
                self.geometry(client,clamp(metadata['box'],bounds))
                if not metadata['floating']: self.expression('float',client,action='disable')
            else:
                if action=='maximize': record['maximize'] = {'box':self.box(client),'floating':client['floating']}
                else: record.pop('maximize',None)
                self.geometry(client,bounds if action=='maximize' else snap_box(bounds,argument))
            atomic_write(self.path,self.saved)
        elif action=='workspace':
            if not re.fullmatch(r'[1-9][0-9]{0,2}',argument): raise ValueError('Workspace must be 1–999')
            self.expression('move',client,workspace=int(argument),follow=False)
        else: raise ValueError('Unknown window operation')


def main():
    try:
        action = sys.argv[1]; args = sys.argv[2:]
        if action not in ('minimize','restore','focus','toggle','close','maximize','snap','workspace','float-all','preview'): raise ValueError('Unknown operation')
        manager = Windows()
        argument = ''
        if action=='float-all':
            active=next((c for c in manager.clients if c.get('focusHistoryID')==0 and c.get('mapped') and c['workspace']['name']!='special:minimized'),None)
            for client in manager.clients:
                if client.get('mapped') and not client['floating'] and client['workspace']['name']!='special:minimized': manager.geometry(client,manager.box(client))
            if active: manager.focus(active)
            return
        if action=='snap': argument = args.pop(0)
        address = args.pop(0) if args else json.loads(call('activewindow','-j')).get('address','')
        if action=='restore' and not sys.argv[2:]:
            minimized = [c for c in manager.clients if c['workspace']['name']=='special:minimized']
            if not minimized: return
            address = min(minimized,key=lambda c:c.get('focusHistoryID',9999))['address']
        if action=='workspace': argument = args.pop(0)
        if args: raise ValueError('Unexpected arguments')
        if action=='preview':
            client = manager.window(address)
            print(json.dumps({'area':area(manager.monitor(client),manager.bar(client))})); return
        manager.execute(action,address,argument)
    except (ValueError,KeyError,IndexError,OSError,subprocess.TimeoutExpired) as error:
        print(str(error),file=sys.stderr); raise SystemExit(2)


if __name__ == '__main__':
    runtime=Path(os.environ.get('XDG_RUNTIME_DIR') or '/tmp/overwatch-'+str(os.getuid()))/'overwatch'
    runtime.mkdir(parents=True,exist_ok=True,mode=0o700)
    with (runtime/'window-ops.lock').open('a') as lock:
        os.chmod(lock.name,0o600)
        fcntl.flock(lock,fcntl.LOCK_EX)
        main()
