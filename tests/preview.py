#!/usr/bin/env python3
"""Temporary live panel preview; never replaces or stops the installed shell.

Run for at most five minutes. External commands are blocked, PipeWire and the
system bus are unavailable, and idle/lock services are never instantiated.
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import argparse
import time

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Cycle both monitors and capture panels, then exit")
    options=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='overwatch-preview-') as folder:
        base = Path(folder)
        shell = base/'shell'; shutil.copytree(ROOT/'shell',shell)
        bin_dir = base/'bin'; bin_dir.mkdir()
        python = shutil.which('python3')
        worker = shell/'scripts/preferences.py'
        (bin_dir/'python3').write_text('#!'+python+'\nimport os,sys\nfrom pathlib import Path\nif len(sys.argv)==2 and Path(sys.argv[1]).resolve()==Path('+repr(str(worker))+'):\n os.execv('+repr(python)+',["python3",sys.argv[1]])\nraise SystemExit(125)\n')
        for name in ['sh','bash','hyprctl','nmcli','bluetoothctl','brightnessctl','wpctl','wl-copy','wl-paste',
                     'cliphist','grim','slurp','swash','wf-recorder','powerprofilesctl','pw-play','qs','systemctl',
                     'kitty','uwsm','setsid','pkill','jq','find','fd']:
            (bin_dir/name).write_text('#!'+python+'\nimport sys\nprint("PREVIEW: system operation blocked",file=sys.stderr)\nraise SystemExit(125)\n')
        for file in bin_dir.iterdir(): file.chmod(0o700)
        (bin_dir/'dbus-daemon').symlink_to(shutil.which('dbus-daemon'))
        bus_config = base/'bus.conf'
        bus_config.write_text('<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen><policy context="default"><allow send_destination="*"/><allow receive_sender="*"/><allow own="*"/></policy></busconfig>')
        assets = shell/'services/Assets.qml'
        source = assets.read_text().replace('Quickshell.env("HOME") + "/.local/share/overwatch/"', json.dumps(str(base/'missing-assets')+'/'))
        assets.write_text(source)
        (shell/'shell.qml').write_text('''//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "panels"
import "wallpaper"
import qs.services
import qs.core
ShellRoot {
    Launcher { id: launcher }
    Control { id: controlPanel }
    NotifHistory { id: notificationPanel }
    Directives { id: sessionPanel }
    Diagnostics { }
    Settings { id: settingsPanel }
    Overview { id: overviewPanel }
    Calendar { id: calendarPanel }
    Osd { }
    Variants {
        model: Quickshell.screens
        Scope {
            required property var modelData
            Wallpaper { screen: modelData }
            PanelWindow {
                screen: modelData
                anchors { top: true; left: true; right: true }
                implicitHeight: 48
                exclusionMode: ExclusionMode.Ignore
                color: Theme.surface
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                WlrLayershell.namespace: "overwatch-preview-toolbar"
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Text { text: "ISOLATED PREVIEW"; color: Theme.warning; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: ["launcher","control","notifications","settings","overview","calendar"]
                        Button { required property string modelData; text: modelData; onClicked: Shell.toggle(modelData, parent.parent.QsWindow.window.screen) }
                    }
                    Button { text: "End preview"; onClicked: Qt.quit() }
                }
            }
        }
    }
    IpcHandler {
        target: "preview"
        function open(panel: string, monitor: string): void {
            Shell.close()
            var origin = Quickshell.screens.find(s => s.name === monitor)
            Shell.toggle(panel, origin)
        }
        function appearance(scale: string, stealth: string): void { Preferences.set("appearance","textScale",Number(scale)); Preferences.set("appearance","stealth",stealth==="true") }
        function page(value: string): void { Shell.settingsPage=value }
        function keyboard(): string { return launcher.previewKeyboard() }
        function navigate(panel: string): bool { var window={control:controlPanel,notifications:notificationPanel,session:sessionPanel,settings:settingsPanel,overview:overviewPanel,calendar:calendarPanel}[panel]; return window ? window.previewNavigation() : false }
        function capture(panel: string, path: string): bool { var window={launcher:launcher,control:controlPanel,notifications:notificationPanel,session:sessionPanel,settings:settingsPanel,overview:overviewPanel,calendar:calendarPanel}[panel]; return window ? window.previewCapture(path) : false }
        function finish(): void { Qt.quit() }
        function state(): string { return JSON.stringify({open:Shell.open, monitor:Shell.panelMonitor, screens:Quickshell.screens.map(s => ({name:s.name,width:s.width,height:s.height})), preferences:Preferences.status,ready:Preferences.ready}) }
    }
    Timer { interval: 300000; running: true; onTriggered: Qt.quit() }
    Connections { target: Preferences; function onReadyChanged() { if (Preferences.ready) Shell.toggle("launcher") } }
}
''')
        if not options.check:
            source=(shell/'shell.qml').read_text()
            source='\n'.join(line for line in source.splitlines() if not line.strip().startswith(('function keyboard():','function navigate(panel:','function capture(panel:')))+'\n'
            (shell/'shell.qml').write_text(source)
        if options.check:
            launcher_file=shell/'panels/Launcher.qml'
            launcher_source=launcher_file.read_text().replace('import QtQuick','import QtQuick\nimport QtTest',1)
            launcher_source=launcher_source.replace('    id: win', '    id: win\n    TestCase { id: keyboardEvents; name: "PreviewKeyboard"; when: false }\n    function previewKeyboard() {\n        input.forceActiveFocus()\n        keyboardEvents.keyClick(Qt.Key_A,Qt.ControlModifier)\n        keyboardEvents.keyClick(Qt.Key_Backspace)\n        for (var letter of "=2+2") keyboardEvents.keyClick(letter)\n        var typed=input.text==="=2+2"\n        var calculated=win.results.length===1 && win.results[0].copy==="4"\n        keyboardEvents.keyClick(Qt.Key_Tab)\n        var traversed=!input.activeFocus\n        keyboardEvents.keyClick(Qt.Key_Escape)\n        return JSON.stringify({typed:typed,calculated:calculated,tabMoved:traversed,escapeClosed:Shell.open===""})\n    }',1)
            launcher_file.write_text(launcher_source)
            for panel_name in ['Control','NotifHistory','Directives','Settings','Overview','Calendar']:
                file=shell/'panels'/(panel_name+'.qml')
                contents=file.read_text().replace('import QtQuick','import QtQuick\nimport QtTest',1)
                contents=contents.replace('    id: win','    id: win\n    TestCase { id: navigationEvents; name: "'+panel_name+'PreviewNavigation"; when: false }\n    function previewNavigation() { navigationEvents.keyClick(Qt.Key_Tab); navigationEvents.wait(20); navigationEvents.keyClick(Qt.Key_Escape); navigationEvents.wait(20); return Shell.open==="" }',1)
                file.write_text(contents)
        if options.check:
            for panel_name,item in {'Launcher':'panel','Control':'panel','NotifHistory':'panel','Directives':'keys','Settings':'surface','Overview':'surface','Calendar':'surface'}.items():
                file=shell/'panels'/(panel_name+'.qml')
                file.write_text(file.read_text().replace('    id: win','    id: win\n    function previewCapture(path) { return '+item+'.grabToImage(result => result.saveToFile(path)) }',1))
        # The toolbar delegate receives its screen through a stable parent id.
        source = (shell/'shell.qml').read_text().replace('            PanelWindow {\n                screen:', '            PanelWindow {\n                id: toolbar\n                screen:').replace('parent.parent.QsWindow.window.screen','toolbar.screen')
        (shell/'shell.qml').write_text(source)
        env = {**os.environ,'PATH':str(bin_dir),'XDG_CONFIG_HOME':str(base/'config'),
               'XDG_STATE_HOME':str(base/'state'),'XDG_DATA_HOME':str(base/'data'),'QT_QPA_PLATFORM':'wayland',
               'PIPEWIRE_REMOTE':'overwatch-preview-unavailable',
               'DBUS_SYSTEM_BUS_ADDRESS':'unix:path='+str(base/'no-system-bus')}
        print('PREVIEW_PATH='+str(shell),flush=True)
        command=[shutil.which('dbus-run-session'),'--config-file='+str(bus_config),'--',shutil.which('qs'),'-p',str(shell),'--no-color']
        if not options.check:
            try: return subprocess.run(command,env=env,timeout=305).returncode
            except subprocess.TimeoutExpired: return 1
        log=base/'preview.log'
        capture=Path('/tmp/overwatch-preview-evidence'); capture.mkdir(mode=0o700,exist_ok=True); capture.chmod(0o700)
        with log.open('w') as stream:
            process=subprocess.Popen(command,env=env,stdout=stream,stderr=subprocess.STDOUT)
            def ipc(*args):
                return subprocess.run([shutil.which('qs'),'-p',str(shell),'ipc','call','preview',*args],text=True,capture_output=True,timeout=5)
            try:
                for attempt in range(30):
                    time.sleep(.1)
                    reply=ipc('state')
                    if reply.returncode==0 and json.loads(reply.stdout).get("ready"): break
                else: raise RuntimeError('Preview did not become ready')
                state=json.loads(reply.stdout); print('PREVIEW_STATE='+json.dumps(state),flush=True)
                for screen in state['screens']:
                    for scale,stealth,panel,page in [("1","false","launcher",""),("1.5","false","launcher",""),("1.5","false","settings","Appearance"),("1.5","true","settings","Network"),("1.5","true","control",""),("1.5","true","notifications",""),("1.5","true","session",""),("1.5","true","overview",""),("1","true","calendar","")]:
                        ipc('appearance',scale,stealth)
                        if page: ipc('page',page)
                        ipc('open',panel,screen['name']); time.sleep(.45)
                        image=capture/(screen['name']+'-'+panel+'-'+(page or 'main')+'-'+scale+'.png')
                        image.unlink(missing_ok=True)
                        result=ipc('capture',panel,str(image))
                        if result.returncode or result.stdout.strip()!='true': raise RuntimeError('Panel capture failed: '+result.stdout+result.stderr)
                        for attempt in range(30):
                            if image.exists() and image.stat().st_size: break
                            time.sleep(.1)
                        else: raise RuntimeError('Panel capture did not finish: '+panel)
                        image.chmod(0o600)
                        print('CAPTURE='+str(image),flush=True)
                        if panel=='launcher':
                            keyboard=json.loads(ipc('keyboard').stdout)
                            if not all(keyboard.values()): raise RuntimeError('Native keyboard check failed: '+json.dumps(keyboard))
                            print('KEYBOARD='+screen['name']+' textScale='+scale+' '+json.dumps(keyboard),flush=True)
                        else:
                            navigation=ipc('navigate',panel)
                            if navigation.returncode or navigation.stdout.strip()!='true': raise RuntimeError('Native panel Escape failed: '+panel+' '+navigation.stdout+navigation.stderr)
                            print('NAVIGATION='+screen['name']+' '+panel+' Tab/Escape PASS',flush=True)
                ipc('finish'); process.wait(timeout=5)
            finally:
                if process.poll() is None: process.terminate(); process.wait(timeout=5)
                (capture/'runtime.log').write_text(log.read_text())
                (capture/'runtime.log').chmod(0o600)
        output=log.read_text(); (capture/'runtime.log').write_text(output)
        if any(error in output for error in ['Failed to load configuration','ReferenceError:','TypeError:','Binding loop detected']):
            print(output); return 1
        print('Native isolated panel preview passed on '+str(len(state['screens']))+' available screen(s), at 100% and 150% text scales; captures: '+str(capture),flush=True)
        return 0


if __name__ == '__main__': raise SystemExit(main())
