import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.core
import qs.services
PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "overview"
    property int workspace: 1
    property int selected: 0
    property bool moving: false
    readonly property var items: Windows.list.filter(w => !w.minimized && w.ws===String(workspace))
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    visible: life.retained
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown }
    onShownChanged: if (shown) { moving=false; workspace = Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id>0 ? Hyprland.focusedWorkspace.id : 1; selected = 0; surface.forceActiveFocus() }
    Rectangle { anchors.fill: parent; color: "#aa080e16"; opacity: life.progress; enabled: life.interactive; TapHandler { onTapped: Shell.close() } }
    Item {
        id: surface; anchors { fill: parent; margins: 24 } opacity: life.progress; enabled: life.interactive; focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) Shell.close()
            else if (event.key === Qt.Key_Left) win.selected = Math.max(0,win.selected-1)
            else if (event.key === Qt.Key_Right) win.selected = Math.min(win.items.length-1,win.selected+1)
            else if (event.key === Qt.Key_Return && win.items[win.selected]) { Windows.act("focus",win.items[win.selected].address); Shell.close() }
            else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                var workspace = event.key-Qt.Key_0
                if ((event.modifiers & Qt.AltModifier) && win.items[win.selected]) Windows.move(win.items[win.selected].address,workspace)
                else { win.workspace = workspace; win.selected = 0 }
            } else return
            event.accepted = true
        }
        Column {
            anchors.fill: parent; spacing: 12
            StatusView { width: parent.width; message: Theme.t("SECTOR SURVEILLANCE · Workspace ","Workspace overview · ")+win.workspace; detail: "1–9 choose a workspace; arrows select a window; Enter focuses; Alt+1–9 moves the selection. Drag a card onto a workspace." }
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: 9
                    Button {
                        id: sector; required property int index
                        text: "Workspace "+(index+1); checked: win.workspace===index+1
                        onClicked: { win.workspace=index+1; win.selected=0 }
                        DropArea { anchors.fill: parent; keys: ["application/x-overwatch-window"]; onDropped: drop => { Windows.move(drop.getDataAsString("application/x-overwatch-window"),sector.index+1); drop.acceptProposedAction() } }
                    }
                }
                Button { text: "Go to workspace"; onClicked: { Windows.dispatch("hl.dsp.focus({ workspace = "+win.workspace+" })"); Shell.close() } }
            }
            Flow { width: parent.width; spacing: 6; visible: win.moving
                Repeater { model: 9; Button { required property int index; text: "Move to "+(index+1); enabled: !!win.items[win.selected]; onClicked: { Windows.move(win.items[win.selected].address,index+1); win.moving=false } } }
                Button { text: "Cancel move"; onClicked: win.moving=false }
            }
            Flickable {
            layer.enabled: true
                width: parent.width; height: Math.max(120,surface.height-(win.moving ? 370 : 250)); clip: true
                contentHeight: grid.implicitHeight
                Grid {
                    id: grid; width: parent.width; columns: Math.max(1,Math.floor(width/280)); spacing: 12
                    Repeater {
                        model: win.items
                        Chamfer {
                            id: card; required property var modelData; required property int index
                            width: (grid.width-(grid.columns-1)*grid.spacing)/grid.columns; height: 230
                            fillColor: win.selected===index ? Theme.fill : Theme.surface; strokeColor: win.selected===index ? Theme.focusRing : Theme.border
                            Drag.active: drag.active
                            Drag.dragType: Drag.Automatic
                            Drag.supportedActions: Qt.MoveAction
                            Drag.mimeData: ({"application/x-overwatch-window":modelData.address})
                            DragHandler { id: drag; target: null }
                            TapHandler { onTapped: win.selected=card.index; onDoubleTapped: { Windows.act("focus",card.modelData.address); Shell.close() } }
                            Column {
                                anchors { fill: parent; margins: 10 } spacing: 8
                                Item {
                                    width: parent.width; height: 140
                                    readonly property var toplevel: Hyprland.toplevels.values.find(t => "0x"+t.address===card.modelData.address)
                                    readonly property var entry: DesktopEntries.heuristicLookup(card.modelData.cls)
                                    AppIcon { name: card.modelData.cls; anchors.centerIn: parent; implicitSize: 48; source: Quickshell.iconPath(parent.entry ? parent.entry.icon : card.modelData.cls.toLowerCase(),"application-x-executable"); visible: !capture.hasContent }
                                    ScreencopyView { id: capture; anchors.fill: parent; captureSource: win.shown && parent.toplevel ? parent.toplevel.wayland : null; live: win.shown && win.selected===card.index; constraintSize: Qt.size(width,height) }
                                }
                                Text { width: parent.width; text: card.modelData.title; color: Theme.textPrimary; font.family: Theme.label; font.pixelSize: Theme.bodySize; elide: Text.ElideRight; textFormat: Text.PlainText }
                                Text { text: card.modelData.cls; color: Theme.textSecondary; font.pixelSize: Theme.secondarySize }
                            }
                        }
                    }
                }
                StatusView { anchors.centerIn: parent; width: parent.width; visible: !win.items.length; message: "No windows in this workspace" }
            }
            Flow {
                width: parent.width; spacing: 8
                Button { text: "Focus"; enabled: !!win.items[win.selected]; onClicked: { Windows.act("focus",win.items[win.selected].address); Shell.close() } }
                Button { text: "Minimize"; enabled: !!win.items[win.selected]; onClicked: Windows.act("minimize",win.items[win.selected].address) }
                Button { text: "Move window"; enabled: !!win.items[win.selected]; onClicked: win.moving=!win.moving }
                Button { text: "Snap layouts"; enabled: !!win.items[win.selected]; onClicked: { Shell.windowAddress=win.items[win.selected].address; Shell.toggle("snap",win.screen) } }
                Button { text: "Close overview"; onClicked: Shell.close() }
            }
        }
    }
}
