import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Right-hand panel listing every notice still on record.
PanelWindow {
    id: win
    property var expandedApps: ({})
    readonly property bool shown: Shell.open === "notifications"
    visible: lifecycle.retained
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    PanelLifecycle { id: lifecycle; requested: win.shown && !Shell.locked }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "overwatch-panel"
    WlrLayershell.keyboardFocus: lifecycle.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onShownChanged: if (shown) { burst.fire(); panel.forceActiveFocus() }

    Rectangle {
        anchors.fill: parent
        enabled: lifecycle.interactive
        opacity: lifecycle.progress
        color: Qt.rgba(0.02, 0.03, 0.04, 0.28)
        TapHandler { onTapped: point => { var p = point.position; if (p.x < panel.x || p.x > panel.x + panel.width || p.y < panel.y || p.y > panel.y + panel.height) Shell.close() } }
    }

    Item {
        id: panel
        width: Math.min(440 * Theme.textScale, Math.max(240, win.width - 20))
        // pinned to the right edge; the slide-in only offsets it, so it can never rest in the wrong place
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right; topMargin: 10; bottomMargin: 10; rightMargin: 10 }
        enabled: lifecycle.interactive
        opacity: lifecycle.progress
        transform: Translate { x: Theme.fullMotion ? 1 * (panel.width + 20) * (1 - lifecycle.progress) : 0 }
        focus: true
        Keys.onEscapePressed: Shell.close()

        Chamfer { anchors.fill: parent; cut: 14; tr: false; br: false; fillColor: Theme.panelSolid }
        Backdrop { role: "panel_history"; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1; leftMargin: 15 } height: 150 }
        StaticBurst { id: burst; anchors.fill: parent; anchors.margins: 1; anchors.leftMargin: 15 }
        TapHandler { }

        Column {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 8
            Text { text: Theme.t("Notifications · Dispatch log", "Notifications"); color: Theme.white; font.family: Theme.label; font.pixelSize: Math.round(16 * Theme.textScale) }
            DecodeText { target: Notifs.entries.length + " notifications"; color: Theme.muted }
            Flow {
                width: parent.width; spacing: 8
                Button { text: "Do not disturb"; checked: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
                Button { text: "Clear all"; onClicked: Notifs.clearAll() }
                Button { text: "Retry history"; visible: Notifs.message.length>0; onClicked: Notifs.retry() }
            }
            StatusView { width: parent.width; message: Notifs.message; visible: Notifs.message.length>0; failure: true }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 20; topMargin: 10 }
            clip: true
            spacing: 8
            model: Notifs.groups()
            verticalLayoutDirection: ListView.TopToBottom
            delegate: Column {
                id: notificationGroup
                required property var modelData
                width: list.width; spacing: 8
                Button { width: parent.width; text: modelData.app+" ("+modelData.entries.length+")"; onClicked: { var expanded=Object.assign({},win.expandedApps); expanded[modelData.app]=!expanded[modelData.app]; win.expandedApps=expanded } }
                Flow {
                    width: parent.width; spacing: 6
                    Repeater { model: ["popup","history","sound"]; Button { required property string modelData; text: modelData; checked: Notifs.rule(notificationGroup.modelData.app)[modelData]; onClicked: Notifs.setRule(notificationGroup.modelData.app,modelData,!checked) } }
                }
                Repeater { model: win.expandedApps[modelData.app] ? modelData.entries : modelData.entries.slice(0,1); NotifCard { required property var modelData; n: modelData; popup: false; width: list.width } }
            }
        }
        Image {
            anchors.centerIn: list
            anchors.verticalCenterOffset: -60
            visible: list.count === 0 && !Theme.stealth && status === Image.Ready
            width: 150; height: 150
            source: Assets.ui("spray")
            fillMode: Image.PreserveAspectFit
            opacity: 0.35
        }
        Label {
            anchors.centerIn: list
            visible: list.count === 0
            text: Theme.t("NO NOTICES", "No notifications")
            color: Theme.faint
        }
    }
}
