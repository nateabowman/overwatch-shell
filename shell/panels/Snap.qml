import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "snap"
    property var available: [0,0,0,0]
    property string selection: "left"
    property string error: ""
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    visible: life.retained
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown }
    onShownChanged: if (shown) { query.command = [Windows.tool,"preview",Shell.windowAddress]; query.running = true; body.forceActiveFocus() }
    Process { id: query; stdout: StdioCollector { onStreamFinished: { try { win.available = JSON.parse(text).area; win.error = "" } catch (error) { win.error = "Target window or monitor unavailable" } } } }
    Rectangle { anchors.fill: parent; color: "#66000000"; opacity: life.progress; enabled: life.interactive; TapHandler { onTapped: Shell.close() } }
    Rectangle {
        id: body; anchors.centerIn: parent; width: Math.min(520,win.width-24); height: 420
        color: Theme.surface; border.color: Theme.border; opacity: life.progress; enabled: life.interactive; focus: true
        Keys.onEscapePressed: Shell.close(); TapHandler {}
        Column {
            anchors { fill: parent; margins: 20 } spacing: 12
            StatusView { width: parent.width; message: "Snap layout"; detail: win.error || "Available area: "+win.available[2]+" × "+win.available[3]+" logical pixels" }
            Rectangle {
                width: parent.width; height: 180; color: Theme.surfaceRaised; border.color: Theme.border
                Rectangle {
                    readonly property bool isRight: ["right","tr","br"].indexOf(win.selection)>=0
                    readonly property bool lower: ["bl","br"].indexOf(win.selection)>=0
                    readonly property bool quarter: ["tl","tr","bl","br"].indexOf(win.selection)>=0
                    width: parent.width * (win.selection === "center" ? 0.62 : 0.5)
                    height: parent.height * (quarter ? 0.5 : win.selection === "center" ? 0.72 : 1)
                    x: win.selection === "center" ? (parent.width-width)/2 : isRight ? parent.width-width : 0
                    y: win.selection === "center" ? (parent.height-height)/2 : lower ? parent.height-height : 0
                    color: Theme.interactionFill; border.color: Theme.interaction
                }
            }
            Flow {
                width: parent.width; spacing: 8
                Repeater { model: ["left","right","tl","tr","bl","br","center"]; Button { required property string modelData; text: ({left:"Left half",right:"Right half",tl:"Top left",tr:"Top right",bl:"Bottom left",br:"Bottom right",center:"Center"})[modelData]; checked: win.selection===modelData; onClicked: win.selection=modelData } }
            }
            Flow { width: parent.width; spacing: 8
                Button { text: "Place window"; enabled: !win.error.length; onClicked: { Windows.snap(Shell.windowAddress,win.selection); Shell.close() } }
                Button { text: "Maximize"; onClicked: { Windows.act("maximize",Shell.windowAddress); Shell.close() } }
                Button { text: "Cancel"; onClicked: Shell.close() }
            }
        }
    }
}
