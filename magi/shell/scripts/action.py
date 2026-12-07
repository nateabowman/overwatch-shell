#!/usr/bin/env python3
"""Validated argv-only desktop operations. No shell evaluation."""
import json,os,re,subprocess,sys

def command(args):
    if not args: raise ValueError('Missing action')
    op=args[0]
    if op in ('focus','close','float','move'):
        if len(args)!=(3 if op=='move' else 2) or not re.fullmatch(r'0x[0-9a-fA-F]{1,16}',args[1]): raise ValueError('Invalid window address')
        address='address:'+args[1]
        if op=='move':
            if not re.fullmatch(r'-?[0-9]{1,3}',args[2]) or int(args[2])==0: raise ValueError('Invalid station')
            return ['hyprctl','dispatch','hl.dsp.window.move({ workspace = '+args[2]+', follow = false, window = '+json.dumps(address)+' })']
        expression='hl.dsp.focus({ window = '+json.dumps(address)+' })' if op=='focus' else 'hl.dsp.window.'+{'close':'close','float':'float'}[op]+'({ window = '+json.dumps(address)+' })'
        return ['hyprctl','dispatch',expression]
    if op=='workspace' and len(args)==2 and re.fullmatch(r'-?[0-9]{1,3}',args[1]) and int(args[1])!=0:
        return ['hyprctl','dispatch','hl.dsp.focus({ workspace = '+args[1]+' })']
    if op=='brightness' and len(args)==2 and args[1] in ('+5%','5%-'): return ['brightnessctl','set',args[1]]
    if op=='network' and len(args)==1: return ['nm-connection-editor']
    if op=='bluetooth' and len(args)==1: return ['blueman-manager']
    if op=='logout' and len(args)==1: return ['hyprctl','dispatch','hl.dsp.exit()']
    if op=='poweroff' and len(args)==1: return ['systemctl','poweroff']
    if op=='reboot' and len(args)==1: return ['systemctl','reboot']
    raise ValueError('Invalid operation or arguments')

def main():
    try:
        argv=command(sys.argv[1:])
        if os.environ.get('MAGI_FIXTURE')=='1': raise ValueError('Fixture: mutation blocked')
        result=subprocess.run(argv,timeout=15)
        return result.returncode
    except (ValueError,OSError,subprocess.SubprocessError) as e:
        print(str(e),file=sys.stderr);return 1
if __name__=='__main__': sys.exit(main())
