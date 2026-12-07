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
    readonly property var monitor: Hyprland.monitors.values.find(m => screen && m.name===screen.name)
    readonly property var windows: WindowGroups.resolve(Windows.list,Shell.previewGroup,Shell.previewAddress,Preferences.panels.monitorPolicy==="current" && monitor ? monitor.id : null)
    readonly property bool shown: Shell.previewGroup!=="" && Shell.open==="" && !Shell.locked && windows.length>0
    screen: Shell.screenNamed(Shell.previewMonitor)
    visible: life.retained
    anchors { top: Preferences.panels.taskbarPosition==="top"; bottom: Preferences.panels.taskbarPosition!=="top"; left: true }
    margins { top: Theme.barHeight+Preferences.panels.taskbarSize+8; bottom: Preferences.panels.taskbarSize+8; left: Math.max(8,Math.min(Shell.previewX,(screen ? screen.width : 1600)-implicitWidth-8)) }
    implicitWidth: Math.min(360*Theme.textScale,(screen ? screen.width : 1600)-16)
    implicitHeight: Math.min(620,content.implicitHeight+24)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "overwatch-task-preview"
    PanelLifecycle { id: life; requested: win.shown && !Shell.locked }
    Chamfer { anchors.fill: parent; fillColor: Theme.surface; strokeColor: Theme.line; opacity: life.progress }
    HoverHandler { onHoveredChanged: { Shell.previewHovered=hovered; if (!hovered) Shell.deferPreviewClose() } }
    Flickable {
            layer.enabled: true
        anchors { fill: parent; margins: 12 }
        contentHeight: content.implicitHeight; clip: true
        opacity: life.progress; enabled: life.interactive
        Column {
            id: content; width: parent.width; spacing: 8
            Repeater {
                model: win.windows
                Column {
                    required property var modelData
                    width: content.width; spacing: 4
                    Item {
                        width: parent.width; height: 130
                        readonly property var toplevel: Hyprland.toplevels.values.find(t => "0x"+t.address===modelData.address)
                        AppIcon { name: modelData.cls; anchors.centerIn: parent; implicitSize: 40; source: Quickshell.iconPath(modelData.cls.toLowerCase(),"application-x-executable"); visible: !capture.hasContent }
                        ScreencopyView { id: capture; anchors.fill: parent; captureSource: win.shown && parent.toplevel ? parent.toplevel.wayland : null; live: win.shown; constraintSize: Qt.size(width,height) }
                    }
                    Button { width: parent.width; text: modelData.title+(modelData.minimized ? " · minimized" : ""); onClicked: { Windows.act("focus",modelData.address); Shell.dismissPreview() } }
                }
            }
            Button { width: parent.width; text: "Window actions and pinning"; onClicked: { Shell.windowGroup=Shell.previewGroup; Shell.windowAddress=Shell.previewAddress; Shell.toggle("windowmenu",win.screen); Shell.dismissPreview() } }
        }
    }
}
