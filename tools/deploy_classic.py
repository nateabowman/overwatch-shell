#!/usr/bin/env python3
"""Review/apply the Classic shell update without restarting or switching desktops.

Only OVERWATCH shell files and preferences are managed. Rollback preserves files
changed since deployment and reports them for manual reconciliation.
"""
import argparse
import copy
import datetime
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import shutil
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def digest(data):
    return hashlib.sha256(data).hexdigest() if data is not None else None


def contents(path):
    if path.is_symlink():
        raise ValueError(f'Refusing to replace symlink: {path}')
    return path.read_bytes() if path.exists() else None


def replace(path, data, mode=0o600):
    if data is None:
        path.unlink(missing_ok=True)
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix='.classic-', dir=path.parent)
    try:
        with os.fdopen(fd, 'wb') as stream:
            stream.write(data); stream.flush(); os.fsync(stream.fileno())
        os.chmod(temporary, mode)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary): os.unlink(temporary)


def plan(config, state, sync_hypr=False):
    installed = config/'quickshell/overwatch'
    changes = []
    def add(path, data, mode):
        before = contents(path)
        if before != data:
            changes.append({'path':path,'before':before,'after':data,'mode':path.stat().st_mode & 0o777 if before is not None else mode})
    for source in sorted((ROOT/'shell').rglob('*')):
        if not source.is_file() or '__pycache__' in source.parts: continue
        relative = source.relative_to(ROOT/'shell')
        target = installed/relative
        data = source.read_bytes()
        if relative.as_posix() == 'scripts/owctl' and target.exists():
            text = target.read_text()
            marker = '# WARDOGS live routing bridge\n'
            if marker in text:
                start = text.index(marker)
                end = text.index('# Routes Hyprland',start)
                bridge = text[start:end]
                if '\nfi\n' not in bridge: raise ValueError('Unrecognized Wardogs bridge; retained installed copy')
                first, body = data.decode().split('\n',1)
                data = (first+'\n'+bridge+body).encode()
            elif '# This dedicated profile always starts OVERWATCH.' in text:
                dedicated=data.decode().replace('#!/usr/bin/env bash\n','#!/usr/bin/env bash\n# This dedicated profile always starts OVERWATCH.\n',1)
                dedicated=dedicated.replace('mode=$(cat "$state" 2>/dev/null || echo overwatch)','mode=overwatch')
                dedicated='\n'.join(line for line in dedicated.split('\n') if 'systemctl --user' not in line or 'hyprpolkitagent.service' not in line)
                data=dedicated.encode()
        add(target,data,source.stat().st_mode & 0o777)
    if sync_hypr:
        for source in sorted((ROOT/'hypr').glob('*.lua')):
            target=config/'hypr/overwatch'/source.name
            text=source.read_text()
            if config != Path.home()/'.config':
                text=text.replace('~/.config/quickshell/overwatch',str(installed))
                text=text.replace('home .. "/.config/quickshell/overwatch/nobar.txt"',json.dumps(str(installed/'nobar.txt')))
            if source.name=='autostart.lua' and target.exists():
                # Dedicated greetd profile owns its authentication agent on its private bus.
                previous=target.read_text()
                for extra in ['    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")','    hl.exec_cmd("hyprctl setcursor HL2 32")']:
                    if extra in previous: text=text.replace('end)',extra+'\nend)')
            add(target,text.encode(),source.stat().st_mode & 0o777)
    spec=importlib.util.spec_from_file_location('classic_preferences',ROOT/'shell/scripts/preferences.py')
    preferences=importlib.util.module_from_spec(spec); spec.loader.exec_module(preferences)
    path=config/'overwatch/preferences.json'
    if path.exists():
        previous=preferences.validate(preferences.read_json(path))
    else:
        previous={'version':preferences.VERSION,**copy.deepcopy(preferences.DEFAULTS)}
        legacy=state/'overwatch/state.json'
        if legacy.exists():
            old=preferences.read_json(legacy)
            for key in ('wallpaper','stealth','backdropMode'):
                if key in old: previous['appearance'][key]=old[key]
            if 'soundLevel' in old:
                previous['sound']['level']=old['soundLevel']; previous['sound']['voice']=old['soundLevel']==2
            previous=preferences.validate(previous)
    value=copy.deepcopy(previous)
    value['appearance']['atmosphere']='Classic'
    value['appearance']['stealth']=False
    value['sound']['level']=2; value['sound']['voice']=True
    value['effects']={key:True for key in value['effects']}
    value=preferences.validate(value)
    encoded=lambda v: (json.dumps(v,indent=2,ensure_ascii=False)+'\n').encode()
    if contents(path)!=encoded(value):
        add(path.with_suffix('.last-good.json'),encoded(previous),0o600)
        add(path,encoded(value),0o600)
    # Align OVERWATCH's own compatibility marker with the explicitly selected look.
    add(state/'overwatch/stealth',None,0o600)
    return changes


def rollback(folder):
    manifest=json.loads((folder/'manifest.json').read_text())
    unresolved=[]
    for entry in reversed(manifest['files']):
        path=Path(entry['path'])
        current=digest(contents(path))
        if current==entry['before']: continue
        if current!=entry['after']:
            unresolved.append(str(path)); continue
        original=(folder/entry['backup']).read_bytes() if entry['backup'] else None
        replace(path,original,entry['mode'])
    print(json.dumps({'rollback':str(folder),'preserved_later_edits':unresolved},indent=2))
    return 1 if unresolved else 0


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--apply',action='store_true')
    mode.add_argument('--dry-run',action='store_true')
    mode.add_argument('--rollback',type=Path)
    parser.add_argument('--config-home',action='append',type=Path,help='Profile configuration root; repeat to update every login profile')
    parser.add_argument('--sync-hypr',action='store_true',help='Sync owned Hyprland snippets, retaining profile paths and authentication-agent startup')
    parser.add_argument('--select-overwatch',action='store_true',help='Select Overwatch for next start and disable the optional Wardogs redirect')
    args=parser.parse_args()
    if args.rollback: return rollback(args.rollback.resolve())
    config=Path(os.environ.get('XDG_CONFIG_HOME',Path.home()/'.config'))
    state=Path(os.environ.get('XDG_STATE_HOME',Path.home()/'.local/state'))
    profiles=args.config_home or [config]
    changes=[]
    for profile in profiles: changes.extend(plan(profile.resolve(),state,args.sync_hypr))
    if args.select_overwatch:
        for path,data in [(state/'overwatch/shell',b'overwatch\n'),(state/'wardogs/live-routing',None)]:
            before=contents(path)
            if before!=data: changes.append({'path':path,'before':before,'after':data,'mode':path.stat().st_mode & 0o777 if before is not None else 0o600})
    changes=list({str(c['path']):c for c in changes}.values())
    print(json.dumps({'mode':'apply' if args.apply else 'dry-run','changes':[{'path':str(c['path']),'before':digest(c['before']),'after':digest(c['after'])} for c in changes],
                     'preference_changes':{'atmosphere':'Classic','stealth':False,'sound_mode':'FX + voice','effects':'enabled; motion and battery policies retained'},
                     'wardogs_routing':'redirect disabled for next invocation; running shell is untouched' if args.select_overwatch else 'preserved; active shell is not switched'},indent=2))
    if not args.apply or not changes: return 0
    stamp=datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    folder=state/'overwatch/backups'/('classic-rollout-'+stamp)
    folder.mkdir(parents=True,mode=0o700)
    files=[]
    for index,change in enumerate(changes):
        # Recheck against the reviewed bytes before writing any managed file.
        if contents(change['path'])!=change['before']: raise RuntimeError('File changed during preflight: '+str(change['path']))
        backup=str(index)+'.before' if change['before'] is not None else None
        if backup: replace(folder/backup,change['before'])
        files.append({'path':str(change['path']),'before':digest(change['before']),'after':digest(change['after']),'mode':change['mode'],'backup':backup})
    replace(folder/'manifest.json',(json.dumps({'files':files},indent=2)+'\n').encode())
    try:
        for change in changes:
            replace(change['path'],change['after'],change['mode'])
            if digest(contents(change['path']))!=digest(change['after']): raise RuntimeError('Verification failed: '+str(change['path']))
    except BaseException:
        rollback(folder)
        raise
    print('Verified update. Rollback snapshot: '+str(folder))
    print('No shell was restarted. Profile paths and dedicated authentication-agent startup were preserved.')
    return 0


if __name__=='__main__': raise SystemExit(main())
