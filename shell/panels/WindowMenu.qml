import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.core
import qs.services
import "../services/WindowGroups.js" as WindowGroups
PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "windowmenu"
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    visible: life.retained
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown && !Shell.locked }
    readonly property var monitor: Hyprland.monitors.values.find(m => screen && m.name===screen.name)
    readonly property var windows: WindowGroups.resolve(Windows.list,Shell.windowGroup,Shell.windowAddress,Preferences.panels.monitorPolicy==="current" && monitor ? monitor.id : null)
    Rectangle { anchors.fill: parent; color: "#44000000"; opacity: life.progress; enabled: life.interactive; TapHandler { onTapped: Shell.close() } }
    Chamfer {
        width: Math.min(640,win.width-24); height: Math.min(body.implicitHeight+40,win.height-24)
        anchors.centerIn: parent; fillColor: Theme.surface; strokeColor: Theme.line; opacity: life.progress; enabled: life.interactive
        focus: true; Keys.onEscapePressed: Shell.close(); TapHandler {}
        Flickable {
            layer.enabled: true
            anchors.fill: parent; anchors.margins: 20; clip: true; contentHeight: body.implicitHeight
            Column {
                id: body; width: parent.width; spacing: 8
                Text { text: Shell.windowGroup; font.pixelSize: Theme.bodySize; color: Theme.textPrimary }
                Button {
                    text: Preferences.panels.pins.indexOf(Shell.windowGroup)>=0 ? "Unpin application" : "Pin application"
                    onClicked: { var pins = Preferences.panels.pins.slice(); var index = pins.indexOf(Shell.windowGroup); if (index>=0) pins.splice(index,1); else pins.push(Shell.windowGroup); Preferences.set("panels","pins",pins) }
                }
                Repeater {
                    model: win.windows
                    Column {
                        required property var modelData
                        width: body.width; spacing: 6
                        Button { width: parent.width; text: modelData.title + (modelData.minimized ? " · minimized" : ""); onClicked: { Shell.windowAddress = modelData.address; Windows.act("focus",modelData.address); Shell.close() } }
                        ScreencopyView {
                            width: parent.width; height: 120
                            readonly property var toplevel: Hyprland.toplevels.values.find(t => "0x"+t.address===modelData.address)
                            captureSource: win.shown && toplevel ? toplevel.wayland : null
                            live: win.shown
                            constraintSize: Qt.size(width,height)
                        }
                        Flow {
                            width: parent.width; spacing: 6
                            Button { text: modelData.minimized ? "Restore" : "Minimize"; onClicked: Windows.act(modelData.minimized ? "restore" : "minimize",modelData.address) }
                            Button { text: "Maximize / restore"; onClicked: Windows.act("maximize",modelData.address) }
                            Button { text: "Snap layouts"; onClicked: { Shell.windowAddress = modelData.address; Shell.toggle("snap",win.screen) } }
                            Button { text: "Close window"; destructive: true; onClicked: Windows.act("close",modelData.address) }
                        }
                    }
                }
                StatusView { width: parent.width; visible: !win.windows.length; message: Shell.windowAddress ? "Window no longer available" : "Application has no windows" }
                StatusView { width: parent.width; visible: Operations.label.startsWith("Window") && Operations.state!=="idle"; message: Operations.state; detail: Operations.message; failure: Operations.state==="failure" }
                Button { text: "Retry window operation"; visible: Operations.label.startsWith("Window") && Operations.state==="failure"; onClicked: Operations.retry() }
                Button { text: "Close menu"; onClicked: Shell.close() }
            }
        }
    }
}
