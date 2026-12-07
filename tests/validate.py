#!/usr/bin/env python3
"""Safe validation: private XDG, private D-Bus, offscreen and a command firewall.

No live shell, notifications, lock, network, power or compositor changes. This
checks code loading and fixtures, not physical-monitor or PAM acceptance.
"""
import json
import ast
import os
import re
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]

def run(command, **kwargs):
    result = subprocess.run(command, text=True, capture_output=True, **kwargs)
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    return result.stdout + result.stderr


def main(render_dir=None):
    print(run(['python3','tests/keyboard.py'],cwd=ROOT))
    print(run(['python3','-m','unittest','discover','-s','tests','-v'],cwd=ROOT))
    for script in (ROOT/'shell/scripts').glob('*.py'): ast.parse(script.read_text(),filename=str(script))
    for path in [ROOT/'install.sh',ROOT/'uninstall.sh', *[p for p in (ROOT/'shell/scripts').iterdir() if p.is_file() and (p.read_text(errors='replace').splitlines() or [''])[0] in ('#!/usr/bin/env bash','#!/bin/bash','#!/bin/sh','#!/usr/bin/env sh')]]:
        run(['bash','-n',str(path)])
    for path in (ROOT/'hypr').glob('*.lua'):
        run(['luac','-p',str(path)])
    with tempfile.TemporaryDirectory(prefix='overwatch-validation-') as folder:
        base = Path(folder)
        shell = base/'shell'
        shutil.copytree(ROOT/'shell',shell)
        effects_file=shell/'services/Effects.qml'
        effects_file.write_text(effects_file.read_text().replace('readonly property bool onBattery: UPower.onBattery','property bool onBattery: false'))
        assets_file=shell/'services/Assets.qml'
        assets_file.write_text(assets_file.read_text().replace('readonly property string dir:', 'property string dir:'))
        # Offscreen has no layer-shell backend. Substitute only the window
        # adapter; lifecycle and presentation bodies remain the production code.
        adapter = """import QtQuick
import Quickshell
FloatingWindow {
    implicitWidth: 1600; implicitHeight: 1000
    property FixtureAnchors anchors: FixtureAnchors {}
    property FixtureMargins margins: FixtureMargins {}
    property int exclusionMode: 0
    property int exclusiveZone: 0
    property bool aboveWindows: true
}
"""
        for file in list(shell.rglob('*.qml')):
            content = file.read_text()
            if 'PanelWindow {' in content:
                (file.parent/'FixturePanelWindow.qml').write_text(adapter)
                (file.parent/'FixtureAnchors.qml').write_text('import QtQuick\nQtObject { property bool top: false; property bool bottom: false; property bool left: false; property bool right: false }\n')
                (file.parent/'FixtureMargins.qml').write_text('import QtQuick\nQtObject { property real top: 0; property real bottom: 0; property real left: 0; property real right: 0 }\n')
                content = content.replace('PanelWindow {', 'FixturePanelWindow {')
                content = re.sub(r'^\s*WlrLayershell\.[^\n]+', '', content, flags=re.M)
                file.write_text(content)
        lock=shell/'lock/Lock.qml'
        content=lock.read_text().replace('WlSessionLock {','FixtureLock {').replace('WlSessionLockSurface {','FixtureLockSurface {').replace('PamContext {','FixturePam {')
        content=content.replace('id: root','id: root\n    readonly property bool testLocked: lock.locked\n    property alias testSecure: lock.secure\n    readonly property var testPam: pam',1)
        lock.write_text(content)
        (lock.parent/'FixtureLock.qml').write_text('import QtQuick\nItem { property bool locked: false; property bool secure: false }\n')
        (lock.parent/'FixtureLockSurface.qml').write_text('import QtQuick\nRectangle { width: 1000; height: 800 }\n')
        (lock.parent/'FixturePam.qml').write_text('import QtQuick\nQtObject { property bool responseRequired: false; signal pamMessage(); signal completed(int result); signal error(); function start() {} function respond(value) {} }\n')
        commands = base/'bin'; commands.mkdir()
        (commands/'dbus-daemon').symlink_to(shutil.which('dbus-daemon'))
        bus_config = base/'bus.conf'
        bus_config.write_text('<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen><policy context="default"><allow send_destination="*"/><allow receive_sender="*"/><allow own="*"/></policy></busconfig>')
        runtime = base/'runtime'; runtime.mkdir(mode=0o700)
        real_python = shutil.which('python3')
        # Only preferences and a deterministic search fixture may use Python.
        search_fixture=shell/'scripts/file-search.py'
        search_fixture.write_text('import json,sys,time\nrequest=json.loads(sys.argv[1])\ntime.sleep(.4 if request["query"]=="old" else .05)\nprint(json.dumps({"ok":True,"paths":["/fixture/"+request["query"]]}),flush=True)\n')
        (commands/'python3').write_text('#!'+real_python+'\nimport os,sys\nfrom pathlib import Path\nallowed={'+repr(str(shell/'scripts/preferences.py'))+':2,'+repr(str(search_fixture))+':3}\nif len(sys.argv)>1 and allowed.get(str(Path(sys.argv[1]).resolve()))==len(sys.argv):\n os.execv('+repr(real_python)+',["python3",*sys.argv[1:]])\nraise SystemExit(125)\n')
        tools = ['sh','bash','hyprctl','nmcli','bluetoothctl','brightnessctl','wpctl','wl-copy','wl-paste',
                 'cliphist','grim','slurp','swash','wf-recorder','powerprofilesctl','pw-play','qs','systemctl',
                 'kitty','uwsm','setsid','pkill','jq','find','fd']
        for name in tools:
            (commands/name).write_text('#!'+real_python+'\nimport sys\nprint("Fixture: external operations disabled",file=sys.stderr)\nraise SystemExit(125)\n')
        for path in commands.iterdir():
            if not path.is_symlink(): path.chmod(0o700)
        # Load all presentation components, but never instantiate idle or session lock.
        source = (shell/'shell.qml').read_text()
        source = source.replace('    Component.onCompleted: Sounds.init()','')
        source = source.replace('    Idle { }','').replace('    Lock { }','')
        source = source.replace('import qs.services','import qs.services\nimport qs.core\nimport "services/WindowModel.js" as WindowModel\nimport "services/Calculator.js" as Calculator\nimport "services/WindowGroups.js" as WindowGroups')
        source = source.replace('    Launcher { }','    Launcher { id: launcherPanel }').replace('    Control { }','    Control { id: controlPanel }')
        source = source.replace('    NotifHistory { }','    NotifHistory { id: notificationPanel }').replace('    Directives { }','    Directives { id: sessionPanel }')
        source = source.replace('    WindowMenu { }','    WindowMenu { id: windowMenuPanel }').replace('    TaskPreview { }','    TaskPreview { id: previewPanel }')
        source = source.replace('    Settings { }','    Settings { id: settingsPanel }').replace('    Diagnostics { }','    Diagnostics { id: diagnosticsPanel }').replace('    Overview { }','    Overview { id: overviewPanel }').replace('    Calendar { }','    Calendar { id: calendarPanel }')
        source = source.replace('ShellRoot {','ShellRoot {\n    Lock { id: lockFixture }\n    Taskbar { id: taskbarFixture }')
        source = source.replace('import QtQuick\n','import QtQuick\nimport QtTest\nimport QtQuick.Window\nimport \"services/ShortcutModel.js\" as ShortcutModel\nimport \"services/SettingsCatalog.js\" as SettingsCatalog\n',1)
        source = source.replace('ShellRoot {','''ShellRoot {
    id: harness
    property int step: 0
    property bool failed: false
    property var originalWindows: []
    property string navigationSnapshot: ""
    TestCase { id: keyboardEvents; name: "IntegratedKeyboard"; when: false }
    function taskTab(id) {
        function walk(item) {
            if (item.objectName==="task-"+id) return item
            for (var child of item.children || []) { var found=walk(child); if (found) return found }
            return null
        }
        return walk(taskbarFixture.contentItem)
    }
    DecodeText { id: functionalTextFixture; target: "Functional status" }
    DecodeText { id: decodeFixture; decorative: true; target: "TEST SIGNAL" }

    QtObject {
        id: notificationFixture
        property int expireTimeout: 100000
        property int expired: 0
        function expire() { expired++ }
    }
    function check(value, label) {
        console.log("CHECK " + label + " " + (value ? "PASS" : "FAIL"))
        if (!value) failed = true
    }
    PanelLifecycle { id: life }
    function verifyWindows() {
        function client(address, focus, workspace) { return {address:address, class:"terminal", title:address, mapped:true, workspace:{name:workspace || "1"}, focusHistoryID:focus, monitor:1} }
        var first = WindowModel.snapshot([client("0x1",0),client("0x2",1)],[],"")
        var reordered = WindowModel.snapshot([client("0x2",0),client("0x1",1)],first.order,"")
        harness.check(reordered.order.join() === "0x1,0x2" && reordered.active.address === "0x2", "stable window order and focus")
        var minimized = WindowModel.snapshot([client("0x1",0,"special:minimized"),client("0x2",1)],first.order,"")
        harness.check(minimized.list[0].minimized && minimized.active === null, "minimized window is not active")
        var closed = WindowModel.snapshot([client("0x2",0)],first.order,"")
        harness.check(closed.order.join() === "0x2" && !closed.byAddress["0x1"], "closed windows removed")
        var hidden = WindowModel.snapshot([client("0x1",0),client("0x12",1)],[],"0x12")
        harness.check(hidden.order.join() === "0x1", "hidden addresses match exactly")
        harness.check(first.signature === WindowModel.snapshot([client("0x1",0),client("0x2",1)],first.order,"").signature, "unchanged window signature")
    }
    Timer {
        interval: 40; running: true; repeat: true
        onTriggered: {
            if (!Preferences.ready && harness.step === 0) return
            harness.step++
            switch (harness.step) {
            case 1:
                harness.verifyWindows()
                var grouped=WindowGroups.group([{cls:"Terminal",monitor:0,active:true,minimized:false},{cls:"terminal",monitor:0,active:false,minimized:true},{cls:"Browser",monitor:1,active:false,minimized:false,attention:true}], ["terminal","editor"],0)
                harness.check(grouped.length===2 && grouped[0].windows.length===2 && grouped[0].pinned && grouped[0].active && !grouped[0].minimized && !grouped[1].windows.length,"taskbar grouping pins and monitor filtering")
                var individual=WindowGroups.group([{address:"0x1",cls:"Terminal",monitor:0,title:"first"},{address:"0x2",cls:"Terminal",monitor:0,title:"second"}], ["editor"],0,false)
                var firstTab=individual.find(item=>item.id==="0x1"), secondTab=individual.find(item=>item.id==="0x2")
                harness.check(individual.length===3 && firstTab && firstTab.appId==="terminal" && firstTab.windows[0].title==="first" && secondTab && secondTab.windows[0].title==="second" && individual.find(item=>item.id==="editor").pinned,"per-window taskbar mode preserves application identity")
                harness.check(Search.score("Terminal","term")>Search.score("X terminal","term") && Search.score("Terminal","tml")>=0 && Search.score("Terminal","zz")<0,"search ranking")
                Search.setQuery("=2+2")
                harness.check(Search.results.length===1 && Search.results[0].copy==="4","calculator search result")
                Search.setQuery(">echo hello")
                harness.check(Search.results[0].command==="echo hello" && Operations.state==="idle","command search requires explicit review")
                Search.setQuery("")
                harness.check(Emoji.entries.length>100,"bundled independent emoji data")
                Shell.lockTestRequested()
                harness.check(lockFixture.testLocked && lockFixture.testSeconds===30,"trial acquires lock immediately")
                Shell.lockRequested()
                harness.check(lockFixture.testLocked && lockFixture.testSeconds===0,"production upgrades trial without timed release")
                Shell.lockTestRequested()
                lockFixture.release(false)
                harness.check(lockFixture.testLocked && lockFixture.testSeconds===0,"trial cannot downgrade or release production lock")
                lockFixture.submit("fixture-only")
                lockFixture.testPam.error()
                harness.check(lockFixture.testLocked && lockFixture.secret==="" && lockFixture.state==="denied","authentication failure retains lock and clears secret")
                lockFixture.release(true)
                Shell.lockTestRequested()
                Session.run("suspend")
                harness.check(lockFixture.testLocked && lockFixture.testSeconds===0 && Session.waitingForLock,"suspend upgrades trial and waits for secure acquisition")
                lockFixture.testSecure=true
                harness.check(!Session.waitingForLock && Operations.label==="Session suspend","suspend dispatch follows secure acquisition")
                lockFixture.testSecure=false
                lockFixture.release(true)
                harness.check(!lockFixture.testLocked && !Shell.locked,"authenticated release")
                harness.check(Calculator.calculate("2+3*4") === "14" && Calculator.calculate("-2^2") === "-4" && Calculator.calculate("2^-2") === "0.25", "arithmetic precedence")
                var rejected = 0
                for (var value of ["1/0", "2^101", "process.exit()", "(".repeat(25)+"1"+")".repeat(25)]) { try { Calculator.calculate(value) } catch (error) { rejected++ } }
                harness.check(rejected === 4, "arithmetic bounds and code rejection")
                harness.check(Preferences.appearance.atmosphere === "Classic", "classic default")
                harness.check(Preferences.set("appearance", "textScale", 1.5), "text scaling")
                harness.check(!Preferences.set("appearance", "textScale", 2), "invalid scale rejection")
                life.requested = true
                Notifs.armExpiration("fixture-expiration",notificationFixture)
                var oldTimer=Notifs.expirationTimers["fixture-expiration"]
                notificationFixture.expireTimeout=80
                Notifs.armExpiration("fixture-expiration",notificationFixture)
                harness.check(!oldTimer.running && Notifs.expirationTimers["fixture-expiration"]!==oldTimer,"replacement notification cancels prior expiration")
                Shell.toggle("launcher",{name:"monitor-A"})
                Preferences.set("launcher","fileSearch",true)
                Preferences.set("launcher","folders",["/tmp"])
                Search.setQuery("old")
                break
            case 2:
                // Wait for the first animation frame before interrupting it.
                // Loading all panels can defer the offscreen render tick.
                if (life.progress <= 0) { harness.step--; break }
                harness.check(life.retained && life.interactive && life.phase === "opening", "opening lifecycle")
                harness.check(launcherPanel.visible, "launcher opens")
                life.requested = false
                Shell.close()
                break
            case 3:
                harness.check(life.retained && !life.interactive && life.phase === "closing", "closing retains surface and releases input")
                life.requested = true
                Shell.toggle("control",{name:"monitor-B"})
                harness.check(launcherPanel.originMonitor==="monitor-A" && controlPanel.originMonitor==="monitor-B","closing surface retains originating monitor")
                break
            case 4:
                if (!notificationFixture.expired) { harness.step--; break }
                harness.check(notificationFixture.expired===1 && !Notifs.expirationTimers["fixture-expiration"],"notification expiration releases timer once")
                harness.check(life.progress > 0 && life.progress < 1 && life.interactive, "interrupted close reopens")
                harness.check(controlPanel.visible && Network.active, "control opens with network polling")
                Notifs.entries=[{id:"fixture",appName:"Fixture application",summary:"Long notice "+"text ".repeat(20),body:"Readable notification body",urgency:1,timestamp:Date.now()}]
                Shell.toggle("notifications")
                break
            case 5:
                harness.check(notificationPanel.visible && Notifs.groups()[0].entries.length===1 && Notifs.actions("fixture").length===0, "grouped historical notification has no expired actions")
                Shell.toggle("session")
                break
            case 6:
                harness.check(sessionPanel.visible, "session opens without action")
                Shell.close()
                life.requested = false
                break
            case 7: Shell.toggle("diagnostics"); break
            case 8: harness.check(diagnosticsPanel.visible, "diagnostics opens"); harness.check(Object.keys(Preferences.tools).length>0,"dependency report arrives without rebuilding repeaters"); Shell.toggle("settings"); Shell.settingsPage="Audio"; Search.setQuery("new"); break
            case 9: Shell.settingsPage="Network"; break
            case 10: Shell.settingsPage="Displays"; break
            case 11:
                Windows.list=[{address:"0xdead",cls:"fixture",title:"Long window title "+"text ".repeat(30),ws:"1",minimized:false,monitor:0,active:true},{address:"0xbeef",cls:"fixture",title:"Minimized window",ws:"1",minimized:true,monitor:0,active:false}]
                Shell.toggle("overview"); break
            case 12: harness.check(overviewPanel.visible && overviewPanel.items.length===1,"overview opens with fixture window"); Shell.close(); break
            case 13:
                harness.check(life.phase === "closed" && !life.retained, "closing completes")
                Preferences.set("motion", "mode", "disabled")
                life.requested = true
                break
            case 14:
                harness.check(life.progress === 1 && life.phase === "open", "disabled motion opens immediately")
                life.requested = false
                break
            case 15:
                harness.check(life.progress === 0 && !life.retained, "disabled motion closes immediately")
                Preferences.set("motion", "mode", "reduced")
                life.requested = true
                break
            case 18:
                harness.check(life.phase === "open", "reduced motion opens")
                harness.check(Search.files.join()==="/fixture/new" && !Search.pending,"cancelled search cannot replace newer results")
                Preferences.set("launcher","fileSearch",false)
                Preferences.set("launcher","folders",[])
                life.requested = false
                break
            case 19: Shell.toggle("calendar"); break
            case 20:
                harness.check(calendarPanel.visible,"calendar opens")
                calendarPanel.month=new Date(2026,11,1); calendarPanel.step(1)
                harness.check(calendarPanel.month.getFullYear()===2027 && calendarPanel.month.getMonth()===0 && calendarPanel.days.length===42,"calendar month navigation across year")
                Shell.close(); break
            case 21:
                Shell.previewGroup="fixture"; Shell.previewAnchor=true
                harness.check(life.phase === "closed", "reduced motion closes")
                Preferences.flush()
                break
            case 22: harness.check(previewPanel.visible && previewPanel.windows.length===2,"hover preview with capture fallbacks"); Shell.dismissPreview(); Shell.windowGroup="fixture"; Shell.toggle("windowmenu"); break
            case 23: harness.check(windowMenuPanel.visible && windowMenuPanel.windows.length===2,"populated window context menu"); Shell.close(); break
            case 24:
                Preferences.set("panels","groupApplications",false)
                Preferences.set("panels","autoHide",true)
                harness.originalWindows=Windows.list.slice()
                break
            case 25:
                var tab=harness.taskTab("0xdead")
                harness.check(!!tab,"real ungrouped taskbar delegate exists")
                if (tab) tab.preview()
                break
            case 26:
                harness.check(previewPanel.windows.length===1 && previewPanel.windows[0].address==="0xdead" && !taskbarFixture.hiding,"ungrouped task hover targets one window and holds auto-hide open")
                var tab=harness.taskTab("0xdead")
                if (tab) { taskbarFixture.contentItem.Window.window.requestActivate(); tab.forceActiveFocus(); keyboardEvents.wait(10); keyboardEvents.keyClick(Qt.Key_F10,Qt.ShiftModifier) }
                break
            case 27:
                harness.check(windowMenuPanel.shown && windowMenuPanel.windows.length===1 && Shell.windowGroup==="fixture" && Shell.windowAddress==="0xdead","Shift F10 opens selected window actions with application pin identity")
                Windows.list=Windows.list.filter(w => w.address!=="0xdead")
                break
            case 28:
                harness.check(windowMenuPanel.windows.length===0,"closed selected window does not retarget sibling")
                Shell.close(); Windows.list=harness.originalWindows
                Preferences.set("panels","groupApplications",true)
                break
            case 29:
                var tab=harness.taskTab("fixture")
                harness.check(!!tab,"real grouped taskbar delegate exists")
                if (tab) { tab.preview(); taskbarFixture.contentItem.Window.window.requestActivate(); tab.forceActiveFocus(); keyboardEvents.wait(10); keyboardEvents.keyClick(Qt.Key_Menu) }
                break
            case 30:
                harness.check(windowMenuPanel.windows.length===2 && Shell.windowAddress==="","Menu key opens grouped windows")
                Shell.close(); Preferences.set("panels","pins",["editor"])
                break
            case 31:
                var tab=harness.taskTab("editor")
                if (tab) tab.openMenu()
                harness.check(tab && Shell.windowGroup==="editor" && Shell.windowAddress==="" && windowMenuPanel.windows.length===0,"pinned application without windows has stable menu identity")
                harness.check(WindowGroups.resolve(harness.originalWindows,"fixture","",1).length===0 && WindowGroups.resolve(harness.originalWindows,"fixture","",0).length===2,"preview resolution honors monitor policy")
                Shell.close(); Preferences.set("panels","autoHide",false)
                Preferences.set("panels","groupApplications",false)
                Preferences.preset("Operational"); Preferences.set("sound","level",2)
                Sounds.have={click:1,voice_fixture:1,amb_lock:1}; Sounds.ready=true
                var tools=Object.assign({},Preferences.tools); tools["pw-play"]=true; tools.cava=true; Preferences.tools=tools
                harness.check(Effects.enabled("voice"),"explicit voice works under Operational")
                Preferences.cycleSounds(); harness.check(Preferences.sound.level===1 && !Preferences.sound.voice,"sound cycle selects effects")
                Preferences.cycleSounds(); harness.check(Preferences.sound.level===0 && !Effects.enabled("sounds"),"sound cycle selects silent")
                Preferences.cycleSounds(); harness.check(Preferences.sound.level===2 && Preferences.sound.voice,"sound cycle selects voice")
                Preferences.preset("Classic"); Preferences.set("motion","mode","full")
                harness.check(functionalTextFixture.text===functionalTextFixture.target && !functionalTextFixture.animate,"functional text is never withheld by decoding")
                harness.check(Effects.enabled("decode") && Effects.enabled("scanlines"),"classic restores supported decorative effects")
                Effects.onBattery=true
                harness.check(!Effects.enabled("scanlines") && !Effects.enabled("waveform") && !Effects.enabled("ambient") && Effects.enabled("decode") && Effects.enabled("voice"),"battery pauses continuous work but preserves interaction and voice")
                Effects.onBattery=false
                Preferences.set("appearance","stealth",true)
                harness.check(Effects.status.every(e => !e.effective),"stealth suppresses all effects")
                Preferences.set("appearance","stealth",false); Preferences.set("motion","mode","reduced")
                harness.check(!Effects.enabled("decode") && decodeFixture.text===decodeFixture.target,"reduced motion immediately reveals decorative text")
                Preferences.set("effects","scanlines",false)
                harness.check(!Shell.scanlines && Effects.reason("scanlines")==="Disabled","scanline choice shares persistent policy")
                Preferences.set("motion","mode","full")
                Effects.staticAvailable=false
                harness.check(Effects.reason("static")==="Static artwork unavailable","missing artwork is explained")
                Preferences.tools=Object.assign({},Preferences.tools,{cava:false})
                harness.check(Effects.reason("waveform")==="cava unavailable","missing waveform dependency is explained")
                Preferences.set("motion","mode","reduced")
                Sounds.have={}; harness.check(Effects.reason("voice")==="Game sound assets unavailable","missing sound assets are explained")
                var shortcuts=ShortcutModel.build([{modmask:64,key:"Space",dispatcher:"exec",arg:"/path/owctl launcher"},{modmask:64,key:"Space",dispatcher:"exec",arg:"other"}],true)
                harness.check(shortcuts.entries[0].binding==="SUPER+Space" && shortcuts.entries[0].conflict && shortcuts.entries[1].binding==="Unbound","live shortcuts show binding conflicts and unbound actions")
                harness.check(ShortcutModel.build([],false).entries[0].source==="Documented default","offline shortcuts explicitly label defaults")
                Search.setQuery("voice")
                harness.check(Search.results.some(r => r.setting==="voice"),"launcher search discovers individual settings")
                harness.navigationSnapshot=JSON.stringify(Preferences.values)
                Shell.openSetting("voice")
                break
            case 32:
                var target=settingsPanel.contentItem
                harness.check(Shell.open==="settings" && Shell.settingsPage==="Appearance" && Shell.settingsTarget==="voice","setting navigation opens correct page")
                harness.check(settingsPanel.focusedSetting()==="setting-voice","setting navigation focuses the voice control")
                harness.check(JSON.stringify(Preferences.values)===harness.navigationSnapshot,"setting navigation does not change preferences")
                Shell.openSetting("text-size")
                break
            case 33:
                harness.check(settingsPanel.focusedSetting()==="setting-text-size","text size search focuses the correct control")
                Shell.openSetting("taskbar-grouping")
                break
            case 34:
                harness.check(settingsPanel.focusedSetting()==="setting-taskbar-grouping","taskbar grouping search focuses the correct control")
                Shell.close(); Preferences.flush()
                break
            case 35:
                Shell.toggle("settings")
                for (var entry of SettingsCatalog.entries) {
                    Shell.settingsPage=entry.page
                    harness.check(settingsPanel.hasTarget(entry.id),"settings catalog target "+entry.id)
                }
                Shell.close()
                break
            case 40:
                harness.check(!Preferences.pending && !Preferences.dirty, "preference save completed")
                console.log(harness.failed ? "HARNESS FAIL" : "HARNESS PASS")
                Qt.quit()
                break
            }
        }
    }
''')
        settings_file=shell/'panels/Settings.qml'
        settings_file.write_text(settings_file.read_text().replace('    id: win','    id: win\n    function captureSurface(callback) { return surface.grabToImage(callback) }\n    function hasTarget(id) { return !!detail.findTarget(id) }\n    function focusedSetting() { var target=detail.findTarget(Shell.settingsTarget); return target && target.activeFocus ? target.objectName : \"\" }',1))
        if render_dir:
            render_dir=Path(render_dir).resolve(); render_dir.mkdir(parents=True,exist_ok=True,mode=0o700); render_dir.chmod(0o700)
            source=source.replace('    property bool failed: false', '    property string renderDir: '+json.dumps(str(render_dir))+'\n    property string realAssets: '+json.dumps(str(Path.home()/'.local/share/overwatch')+'/')+'\n    property bool capturePending: false\n    property bool failed: false')
            source=source.replace('    function taskTab(id)', '''    function capture(name) {
        capturePending=true
        var accepted=settingsPanel.captureSurface(result => {
            harness.check(result.saveToFile(harness.renderDir+"/"+name+".png"),"render "+name)
            harness.capturePending=false
        })
        if (!accepted) { check(false,"capture request "+name); capturePending=false }
    }
    function taskTab(id)''')
            source=source.replace('            harness.step++','            if (harness.capturePending) return\n            harness.step++')
            source=source.replace('                console.log(harness.failed ? "HARNESS FAIL" : "HARNESS PASS")\n                Qt.quit()\n                break', '''                break
            case 41:
                Operations.state="idle"
                Assets.dir="/nonexistent-overwatch-assets/"
                Preferences.preset("Classic"); Preferences.set("motion","mode","full"); Preferences.set("appearance","textScale",1)
                Shell.openSetting("atmosphere")
                break
            case 46: harness.capture("classic-no-assets-100"); break
            case 47: Preferences.set("appearance","textScale",1.5); break
            case 52: harness.capture("classic-no-assets-150"); break
            case 53: Assets.dir=harness.realAssets; Sounds.have={click:1,voice_fixture:1,amb_lock:1}; Sounds.ready=true; Preferences.set("appearance","textScale",1); break
            case 58: harness.capture("classic-assets-100"); break
            case 59: Preferences.set("appearance","textScale",1.5); break
            case 64: harness.capture("classic-assets-150"); break
            case 65: Preferences.set("appearance","stealth",true); break
            case 70: harness.capture("stealth-150"); break
            case 71:
                Shell.openSetting("voice")
                break
            case 76: harness.capture("effects-status-150"); break
            case 77: Shell.openSetting("shortcuts"); break
            case 82: harness.capture("shortcuts-150"); break
            case 83:
                Preferences.set("motion","mode","reduced"); Preferences.flush()
                break
            case 90:
                console.log(harness.failed ? "HARNESS FAIL" : "HARNESS PASS")
                Qt.quit()
                break''')
        (shell/'shell.qml').write_text(source)
        env = {**os.environ, 'PATH':str(commands), 'QT_QPA_PLATFORM':'offscreen',
               'XDG_CONFIG_HOME':str(base/'config'),'XDG_STATE_HOME':str(base/'state'),
               'XDG_DATA_HOME':str(base/'data'), 'DBUS_SYSTEM_BUS_ADDRESS':'unix:path='+str(base/'no-system-bus'), 'PIPEWIRE_REMOTE':'overwatch-validation-unavailable', 'XDG_RUNTIME_DIR':str(runtime),'HYPRLAND_INSTANCE_SIGNATURE':'',
               'WAYLAND_DISPLAY':'overwatch-validation-no-display', 'QT_QUICK_BACKEND':'software','DISPLAY':'','NO_AT_BRIDGE':'1'}
        output = run([shutil.which('dbus-run-session'),'--config-file='+str(bus_config),'--',shutil.which('qs'),'-p',str(shell),'--no-color'],env=env,timeout=12)
        print(output)
        if 'HARNESS PASS' not in output or 'HARNESS FAIL' in output or 'Failed to load configuration' in output or any(error in output for error in ['ReferenceError:', 'TypeError:', 'Binding loop detected']):
            raise RuntimeError('Runtime harness did not pass')
        saved = json.loads((base/'config/overwatch/preferences.json').read_text())
        assert saved['appearance']['textScale'] == 1.5
        assert saved['motion']['mode'] == 'reduced'
    print('Safe validation passed (live desktop acceptance remains separate).')


if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--render-dir',help='Private directory for isolated offscreen render evidence')
    main(parser.parse_args().render_dir)
