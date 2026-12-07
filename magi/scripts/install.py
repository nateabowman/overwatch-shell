#!/usr/bin/env python3
"""Manifest-based reversible user and root integration. No implicit system edits."""
import argparse,datetime,hashlib,json,os,re,shlex,shutil,subprocess,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parent.parent

def digest(path):
 if path.is_symlink(): return 'link:'+os.readlink(path)
 if path.is_file(): return hashlib.sha256(path.read_bytes()).hexdigest()
 return None

def write(path,raw,mode=0o644):
 path.parent.mkdir(parents=True,exist_ok=True)
 temp=path.with_name('.'+path.name+'.magi-tmp')
 try:
  temp.write_bytes(raw);temp.chmod(mode);temp.replace(path)
 finally:
  if temp.exists(): temp.unlink()

def prerequisites():
 for program,pattern,minimum in [('qs',r'Quickshell (\d+)\.(\d+)\.(\d+)',(0,3,1)),('Hyprland',r'Hyprland (\d+)\.(\d+)\.(\d+)',(0,56,0))]:
  if not shutil.which(program):raise ValueError('Missing required executable: '+program)
  result=subprocess.run([program,'--version'],capture_output=True,text=True,timeout=5)
  found=re.search(pattern,result.stdout+result.stderr)
  if result.returncode or not found or tuple(map(int,found.groups()))<minimum:raise ValueError('Unsupported '+program+' version; required '+'.'.join(map(str,minimum))+' or newer')
 if not shutil.which('hyprctl'):raise ValueError('Missing required executable: hyprctl')

def targets(args):
 config=Path(os.environ.get('XDG_CONFIG_HOME',str(Path.home()/'.config')))
 data=Path(os.environ.get('XDG_DATA_HOME',str(Path.home()/'.local/share')))
 state=Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))
 if args.kind=='user':
  prerequisites()
  dest=data/'magi';manifest=state/'magi/install-manifest.json'
  files=[(p,dest/p.relative_to(ROOT)) for folder in ('shell','scripts','auth','plymouth') for p in (ROOT/folder).rglob('*') if p.is_file() and '__pycache__' not in p.parts]
  files += [(ROOT/name,dest/name) for name in ('LICENSE','NOTICE.md','README.md','install.sh','uninstall.sh')]
  files += [(p,dest/'docs'/p.name) for p in (ROOT/'docs').glob('*.md')]
  launcher=Path.home()/'.local/bin/magictl'
  # XDG test installation uses an explicit bin directory, independent of HOME.
  if args.bin_dir: launcher=Path(args.bin_dir)/'magictl'
  payload=('#!/bin/sh\nexec python3 '+shlex.quote(str(dest/'scripts/magictl'))+' "$@"\n').encode()
  extra=[(launcher,payload,0o755)]
  if args.wire:
   hypr=config/'hypr/hyprland.lua'
   conflicts=[]
   for p in (config/'hypr').rglob('*'):
    if p.is_file() and p.suffix in ('.conf','.lua'):
     text='\n'.join(line for line in p.read_text(errors='replace').splitlines() if 'magictl' not in line and p.name!='magi.lua' and str(config/'hypr/magi.lua') not in line)
     if any(x in text.lower() for x in ('overwatch','waybar','ags','noctalia','dms')): conflicts.append(str(p))
     if any(x in text for x in ('SUPER, SPACE','SUPER, Tab','SUPER, L','SUPER + Space','SUPER + Tab','SUPER + L')): conflicts.append(str(p)+' (binding)')
   if conflicts: raise ValueError('Conflicting startup or bindings detected: '+', '.join(conflicts)+'. Review coexistence manually; no files changed.')
   snippet=config/'hypr/magi.lua'
   command=json.dumps(shlex.quote(str(launcher))+' ',ensure_ascii=False)
   content=('local magi = '+command+'\n'
            'hl.on("hyprland.start", function() hl.exec_cmd(magi .. "start") end)\n'
            'hl.bind("SUPER + Space", hl.dsp.exec_cmd(magi .. "launcher"))\n'
            'hl.bind("SUPER + Tab", hl.dsp.exec_cmd(magi .. "overview"))\n'
            'hl.bind("SUPER + L", hl.dsp.exec_cmd(magi .. "lock"))\n').encode()
   include='dofile('+json.dumps(str(snippet))+')'
   original=hypr.read_bytes() if hypr.exists() else b''
   extra += [(snippet,content,0o644),(hypr,original if include in original.decode() else original+b'\n'+include.encode()+b'\n',0o644)]
  return manifest,files,extra
 system=Path(args.system_root or '/')
 if system==Path('/') and os.geteuid()!=0: raise ValueError('Root integration requires root')
 manifest=system/'var/lib/magi'/f'{args.kind}-manifest.json'
 dest=system/'usr/share/magi'
 if args.kind=='greetd':
  if system==Path('/'):
   prerequisites()
   for program in ('greetd','Hyprland','qs'): 
    if not shutil.which(program): raise ValueError('Missing prerequisite: '+program)
   if not (system/'etc/pam.d/greetd').is_file(): raise ValueError('greetd PAM configuration missing')
   if not (system/'etc/passwd').read_text().find('greeter:')>=0: raise ValueError('Create a greeter system account using your distribution instructions')
  files=[(p,dest/p.relative_to(ROOT)) for folder in ('shell/auth','shell/assets') for p in (ROOT/folder).rglob('*') if p.is_file()]
  # greeter compositor config has no user desktop services.
  extra=[(system/'etc/greetd/magi-hyprland.lua',b'hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })\nhl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true } })\nhl.on("hyprland.start", function() hl.exec_cmd("qs -p /usr/share/magi/shell/auth/greeter.qml") end)\n',0o644),
         (system/'etc/greetd/config.toml',b'[terminal]\nvt = 1\n[default_session]\ncommand = "Hyprland --config /etc/greetd/magi-hyprland.lua"\nuser = "greeter"\n',0o644)]

 else:
  if system==Path('/') and not shutil.which('plymouth-set-default-theme'): raise ValueError('Plymouth tooling unavailable')
  dest=system/'usr/share/plymouth/themes/magi'
  files=[(p,dest/p.name) for p in (ROOT/'plymouth').iterdir() if p.is_file()]
  extra=[(system/'etc/plymouth/plymouthd.conf',b'[Daemon]\nTheme=magi\nShowDelay=0\n',0o644)]
 return manifest,files,extra

def install(manifest,files,extra,dry):
 previous=json.loads(manifest.read_text()) if manifest.exists() else {'files':{}}
 entries=previous['files'];changes=[]
 for source,dest in files:
  extra.append((dest,source.read_bytes(),0o755 if source.suffix=='.py' or source.name=='magictl' or source.suffix=='.sh' else 0o644))
 for dest,raw,mode in extra:
  key=str(dest);current=digest(dest);old=entries.get(key)
  if old and current!=old['installed']: raise ValueError('Preserving later edit: '+key+'. Restore or move it before upgrading.')
  changes.append((dest,raw,mode))
 if dry:
  for dest,raw,mode in changes: print('WRITE',dest)
  print('MANIFEST',manifest);return
 backup_dir=manifest.parent/('backups-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f'))
 completed=[]
 try:
  for dest,raw,mode in changes:
   key=str(dest)
   if key not in entries:
    backup=None
    if dest.exists() or dest.is_symlink():
     if dest.is_symlink(): raise ValueError('Refusing to replace symlink: '+key)
     backup=backup_dir/str(len(entries));backup.parent.mkdir(mode=0o700,parents=True,exist_ok=True);shutil.copy2(dest,backup)
    entries[key]={'backup':str(backup) if backup else None,'installed':None}
   completed.append((dest,dest.read_bytes() if dest.exists() else None,dest.stat().st_mode&0o777 if dest.exists() else 0o644))
   write(dest,raw,mode);entries[key]['installed']=digest(dest)
  write(manifest,json.dumps({'version':1,'files':entries},indent=2).encode(),0o600)
 except Exception:
  for dest,raw,mode in reversed(completed):
   if raw is None: dest.unlink(missing_ok=True)
   else: write(dest,raw,mode)
  raise
 print('Installed. Manifest:',manifest)

def uninstall(manifest,dry):
 if not manifest.exists(): print('Nothing installed');return
 data=json.loads(manifest.read_text());retained={}
 for key,entry in reversed(list(data['files'].items())):
  path=Path(key)
  if digest(path)!=entry['installed']:
   retained[key]=entry;print('PRESERVED later edit:',path,'; manual backup:',entry['backup']);continue
  print('RESTORE' if entry['backup'] else 'REMOVE',path)
  if not dry:
   if entry['backup']: shutil.copy2(entry['backup'],path)
   else: path.unlink(missing_ok=True)
 if not dry:
  if retained: write(manifest,json.dumps({'version':1,'files':retained},indent=2).encode(),0o600)
  else: manifest.unlink()

def main():
 p=argparse.ArgumentParser()
 p.add_argument('operation',choices=['install','uninstall','rollback'])
 p.add_argument('--kind',choices=['user','greetd','plymouth'],default='user')
 p.add_argument('--dry-run',action='store_true');p.add_argument('--wire',action='store_true')
 p.add_argument('--bin-dir');p.add_argument('--system-root',help='Disposable integration test root only')
 a=p.parse_args()
 try:
  # Removal must not be blocked by startup conflicts or missing prerequisites.
  if a.operation!='install':
   if a.kind=='user': manifest=Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))/'magi/install-manifest.json'
   else:
    if not a.system_root and os.geteuid()!=0: raise ValueError('Root integration requires root')
    manifest=Path(a.system_root or '/')/'var/lib/magi'/f'{a.kind}-manifest.json'
   uninstall(manifest,a.dry_run)
  else:
   manifest,files,extra=targets(a);install(manifest,files,extra,a.dry_run)
  if a.kind=='plymouth': print('Rebuild the initramfs with your distribution tool after install/rollback. No boot image was modified automatically.')
  if a.kind=='greetd': print('No service was enabled or restarted. Review the manifest and test from a recovery VT before enabling greetd.')
  return 0
 except (ValueError,OSError,subprocess.SubprocessError,json.JSONDecodeError) as e: print(str(e),file=sys.stderr);return 1
if __name__=='__main__': sys.exit(main())
