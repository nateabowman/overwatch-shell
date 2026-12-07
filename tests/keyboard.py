#!/usr/bin/env python3
"""Exercise production interaction components using QtTest offscreen events."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory(prefix='overwatch-keyboard-') as folder:
        base = Path(folder)
        core = base/'qs/core'; core.mkdir(parents=True)
        files = ['Button','Field','Slider','Chip','Label','Chamfer']
        for name in files:
            shutil.copy(ROOT/'shell/core'/(name+'.qml'),core)
        theme = (ROOT/'shell/core/Theme.qml').read_text()
        theme = theme.replace('import Quickshell\n','').replace('import Quickshell.Services.UPower\n','').replace('import qs.services\n','')
        theme = theme.replace('Singleton {','QtObject {').replace('Assets.stealth','false').replace('Preferences.appearance.textScale','1').replace('Preferences.appearance.density','"comfortable"').replace('Preferences.motion.mode','"full"').replace('UPower.onBattery','false').replace('Preferences.appearance.atmosphere','"Operational"')
        (core/'Theme.qml').write_text(theme)
        (core/'qmldir').write_text('module qs.core\nsingleton Theme 1.0 Theme.qml\n'+'\n'.join(name+' 1.0 '+name+'.qml' for name in files)+'\n')
        services = base/'qs/services'; services.mkdir()
        (services/'qmldir').write_text('module qs.services\nsingleton Shell 1.0 Shell.qml\n')
        (services/'Shell.qml').write_text('pragma Singleton\nimport QtQuick\nQtObject { function fx(name) {} }\n')
        (base/'tst_interactions.qml').write_text('''import QtQuick
import QtTest
import qs.core
Item {
    width: 500; height: 400
    property int clicks: 0
    Column {
        Button { id: button; text: "Activate"; onClicked: parent.parent.clicks++ }
        Field { id: field; placeholder: "Search" }
        Slider { id: slider; width: 300; value: 0.5; onMoved: next => value=next }
        Chip { id: toggle; width: 300; title: "Toggle"; state: on ? "on" : "off"; onTapped: on=!on }
    }
    Flickable {
        id: scroll; y: 240; width: 350; height: 100; contentHeight: 600
        Button { id: distant; y: 500; text: "Below the fold" }
    }
    TestCase {
        name: "SharedKeyboardControls"; when: windowShown
        function test_button() {
            mouseClick(button); compare(button.parent.parent.clicks,1)
            keyClick(Qt.Key_Return); compare(button.parent.parent.clicks,2)
            keyClick(Qt.Key_Space); compare(button.parent.parent.clicks,3)
            button.enabled=false; keyClick(Qt.Key_Return); compare(button.parent.parent.clicks,3)
            button.enabled=true
        }
        function test_field_and_tab() {
            mouseClick(button); keyClick(Qt.Key_Tab); verify(field.activeFocus)
            for (var letter of "hello") keyClick(letter); compare(field.text,"hello")
            keyClick(Qt.Key_Tab); verify(slider.activeFocus)
        }
        function test_slider() {
            mouseClick(slider,150,18); keyClick(Qt.Key_End); compare(slider.value,1)
            keyClick(Qt.Key_Right); compare(slider.value,1)
            keyClick(Qt.Key_Left); compare(slider.value,0.95)
            keyClick(Qt.Key_Home); compare(slider.value,0)
        }
        function test_toggle() {
            mouseClick(toggle); compare(toggle.on,true)
            keyClick(Qt.Key_Space); compare(toggle.on,false)
        }
        function test_focus_scroll() {
            distant.forceActiveFocus(); wait(1); verify(scroll.contentY>=distant.y+distant.height-scroll.height)
        }
    }
}''')
        env = {**os.environ,'QT_QPA_PLATFORM':'offscreen','QT_QUICK_BACKEND':'software','QT_QPA_PLATFORMTHEME':'','QT_STYLE_OVERRIDE':'Fusion','DISPLAY':'','WAYLAND_DISPLAY':'',
               'DBUS_SYSTEM_BUS_ADDRESS':'unix:path='+str(base/'none'),'DBUS_SESSION_BUS_ADDRESS':'unix:path='+str(base/'none')}
        runner = next((str(p) for p in [Path('/usr/lib/qt6/bin/qmltestrunner'), Path('/usr/lib64/qt6/bin/qmltestrunner')] if p.is_file()), shutil.which('qmltestrunner'))
        if not runner: raise RuntimeError('Qt 6 qmltestrunner is unavailable')
        result = subprocess.run([runner,'-input',str(base),'-import',str(base)],env=env,capture_output=True,text=True,timeout=15)
        print(result.stdout+result.stderr)
        if result.returncode: raise RuntimeError(f'Keyboard interaction tests failed: {runner}, exit {result.returncode}; stdout={result.stdout!r}; stderr={result.stderr!r}')


if __name__=='__main__': main()
