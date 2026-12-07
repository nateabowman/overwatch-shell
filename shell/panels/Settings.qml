import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "../services/SettingsCatalog.js" as SettingsCatalog
PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "settings"
    readonly property var pages: SettingsCatalog.pages
    function revealTarget() {
        if (!shown || !Shell.settingsTarget) return
        var target=detail.findTarget(Shell.settingsTarget)
        if (!target) return
        var point=target.mapToItem(contentViewport.contentItem,0,0)
        contentViewport.contentY=Math.max(0,Math.min(contentViewport.contentHeight-contentViewport.height,point.y<120 ? 0 : point.y-12))
        target.forceActiveFocus()
    }
    Connections { target: Shell; function onSettingsNavigationRequested() { Qt.callLater(win.revealTarget) } }
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    visible: life.retained
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown && !Shell.locked }
    onShownChanged: { if (shown) { search.forceActiveFocus(); Power.refresh(); Displays.refresh(); Preferences.diagnose(); Qt.callLater(win.revealTarget) } }
    Rectangle { anchors.fill: parent; color: "#77000000"; opacity: life.progress; enabled: life.interactive; TapHandler { onTapped: Shell.close() } }
    Chamfer {
        id: surface; anchors.centerIn: parent; width: Math.min(1080,win.width-24); height: Math.min(800,win.height-24)
        fillColor: Theme.surface; strokeColor: Theme.line; opacity: life.progress; enabled: life.interactive
        focus: true; Keys.onEscapePressed: Shell.close(); TapHandler {}
        Column {
            anchors { fill: parent; margins: 16 } spacing: 12
            Row { width: parent.width; spacing: 8
                Field { id: search; width: parent.width-close.width-8; placeholder: "Search settings and controls" }
                Button { id: close; text: "Close"; onClicked: Shell.close() }
            }
            Row {
                width: parent.width; height: parent.height-search.height-12; spacing: 16
                Flickable {
                    id: sidebar; layer.enabled: true; width: Math.min(220*Theme.textScale,parent.width*0.3); height: parent.height
                    contentHeight: navigation.implicitHeight; clip: true
                    Column {
                        id: navigation; width: parent.width; spacing: 6
                        Repeater {
                            model: search.text.trim() ? SettingsCatalog.search(search.text) : win.pages.map(page => ({page:page,name:page,id:""}))
                            Button {
                                required property var modelData; width: navigation.width
                                text: modelData.name; checked: Shell.settingsPage===modelData.page && (!modelData.id || Shell.settingsTarget===modelData.id)
                                onClicked: { if (modelData.id) Shell.openSetting(modelData.id,win.screen); else { Shell.settingsTarget=""; Shell.settingsPage=modelData.page; contentViewport.contentY=0 } }
                            }
                        }
                        StatusView { width: parent.width; visible: !!search.text.trim() && !SettingsCatalog.search(search.text).length; message: "No matching settings" }
                    }
                }
                Flickable {
                    id: contentViewport
                    layer.enabled: true
                    width: parent.width-sidebar.width-16; height: parent.height; clip: true
                    contentHeight: detail.implicitHeight
                    Rectangle { parent: contentViewport; anchors.fill: parent; z: -1; color: Theme.surface }
                    SettingsPage { id: detail; width: parent.width; page: Shell.settingsPage }
                }
            }
        }
    }
}
