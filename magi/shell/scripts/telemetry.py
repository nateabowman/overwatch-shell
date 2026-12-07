#!/usr/bin/env python3
"""Read-only Linux observation. Never equates a link with internet reachability."""
import json, os, pwd, shutil, subprocess, sys, time
from pathlib import Path
from typing import Any, Callable, TypedDict

class Snapshot(TypedDict):
    available: bool
    observedAt: float
    value: Any
    error: str

def run(args):
    result=subprocess.run(args,capture_output=True,text=True,timeout=1.5)
    if result.returncode: raise RuntimeError(result.stderr.strip() or f'{args[0]} exited {result.returncode}')
    return result.stdout.strip()

def reading(fn: Callable[[], Any]) -> Snapshot:
    try: return {'available':True,'observedAt':time.time(),'value':fn(),'error':''}
    except (OSError,ValueError,TypeError,KeyError,IndexError,RuntimeError,subprocess.SubprocessError) as e:
        return {'available':False,'observedAt':time.time(),'value':None,'error':str(e)}

def cpu_ticks(raw):
    numbers=list(map(int,raw.splitlines()[0].split()[1:9]))
    if len(numbers)<4: raise ValueError('Incomplete CPU counters')
    return sum(numbers),numbers[3]+(numbers[4] if len(numbers)>4 else 0)

def memory(raw):
    values={row.split(':')[0]:int(row.split()[1])*1024 for row in raw.splitlines() if ':' in row}
    return {'total':values['MemTotal'],'used':values['MemTotal']-values['MemAvailable']}

class Sampler:
    def __init__(self,proc='/proc',sysfs='/sys'):
        self.proc=Path(proc);self.sysfs=Path(sysfs);self.cpu=None;self.network={};self.history=[]
    def compute(self):
        def utilization():
            now=cpu_ticks((self.proc/'stat').read_text());prev=self.cpu;self.cpu=now
            if prev is None: raise ValueError('Warming up CPU sample')
            total=now[0]-prev[0]
            if total<=0: raise ValueError('No CPU counter progress')
            percent=max(0,min(100,100*(1-(now[1]-prev[1])/total)))
            self.history=(self.history+[round(percent,1)])[-60:]
            return {'percent':round(percent,1),'history':self.history}
        def storage():
            usage=shutil.disk_usage(Path.home());return {'mount':str(Path.home()),'total':usage.total,'used':usage.used}
        return {'cpu':reading(utilization),'memory':reading(lambda:memory((self.proc/'meminfo').read_text())),
                'storage':reading(storage),'uptime':reading(lambda:float((self.proc/'uptime').read_text().split()[0]))}
    def connectivity(self):
        def interfaces():
            links=json.loads(run(['ip','-j','address']));now=time.monotonic();values=[]
            wireless={}
            try:
                for row in (self.proc/'net/wireless').read_text().splitlines()[2:]:
                    parts=row.split();wireless[parts[0].rstrip(':')]=round(min(100,float(parts[2].strip('.'))/70*100))
            except OSError: pass
            for link in links:
                name=link['ifname'];base=self.sysfs/'class/net'/name
                rx=int((base/'statistics/rx_bytes').read_text());tx=int((base/'statistics/tx_bytes').read_text())
                prev=self.network.get(name);self.network[name]=(now,rx,tx)
                elapsed=now-prev[0] if prev else 0
                values.append({'name':name,'state':link.get('operstate','UNKNOWN'),
                    'addresses':[x['local'] for x in link.get('addr_info',[])], 'wifiPercent':wireless.get(name),
                    'rxPerSecond':max(0,(rx-prev[1])/elapsed) if elapsed else None,
                    'txPerSecond':max(0,(tx-prev[2])/elapsed) if elapsed else None})
            return values
        return {'interfaces':reading(interfaces)}
    def expensive(self):
        def gpu():
            if shutil.which('nvidia-smi'):
                output=run(['nvidia-smi','--query-gpu=name,utilization.gpu,temperature.gpu','--format=csv,noheader,nounits'])
                return [{'name':p[0].strip(),'percent':float(p[1]),'temperature':float(p[2])} for p in (row.split(',') for row in output.splitlines())]
            devices=[]
            for path in (self.sysfs/'class/drm').glob('card[0-9]*'):
                busy=path/'device/gpu_busy_percent'
                if not busy.exists(): continue
                temps=list((path/'device/hwmon').glob('hwmon*/temp1_input'))
                devices.append({'name':path.name,'percent':float(busy.read_text()),'temperature':float(temps[0].read_text())/1000 if temps else None})
            if not devices: raise ValueError('No supported GPU observation backend')
            return devices
        def bluetooth():
            text=run(['bluetoothctl','show']);return {'powered':'Powered: yes' in text,'details':text}
        def connections(): return run(['nmcli','-t','-f','NAME,TYPE,DEVICE','connection','show','--active']).splitlines()
        def inhibitors(): return run(['systemd-inhibit','--list','--no-pager'])
        return {'gpu':reading(gpu),'bluetooth':reading(bluetooth),'connections':reading(connections),'inhibitors':reading(inhibitors)}
    def session(self):
        return {'user':reading(lambda:pwd.getpwuid(os.getuid()).pw_name),
                'compositor':reading(lambda:json.loads(run(['hyprctl','version','-j']))),
                'quickshell':reading(lambda:run(['qs','--version'])),
                'pam':reading(lambda: {'service':'login','present':Path('/etc/pam.d/login').is_file()})}

def main():
    sampler=Sampler()
    for line in sys.stdin:
        try:
            command=json.loads(line);action=command.get('action')
            if action=='sample': result={'compute':sampler.compute(),'connectivity':sampler.connectivity()}
            elif action=='discover': result={'devices':sampler.expensive(),'session':sampler.session()}
            else: raise ValueError('Unknown observation request')
            print(json.dumps({'ok':True,**result},allow_nan=False),flush=True)
        except Exception as e: print(json.dumps({'ok':False,'error':str(e)}),flush=True)
if __name__=='__main__': main()
