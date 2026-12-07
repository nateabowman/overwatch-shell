import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "calendar"
    property date month: new Date(new Date().getFullYear(),new Date().getMonth(),1)
    property date selected: new Date()
    readonly property var days: {
        var first=new Date(month.getFullYear(),month.getMonth(),1)
        var start=new Date(first.getFullYear(),first.getMonth(),1-(first.getDay()+6)%7)
        var result=[]
        for (var i=0;i<42;i++) result.push(new Date(start.getFullYear(),start.getMonth(),start.getDate()+i))
        return result
    }
    function step(delta) { month=new Date(month.getFullYear(),month.getMonth()+delta,1) }
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    visible: life.retained
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown }
    onShownChanged: if (shown) Qt.callLater(() => { if (win.shown) surface.forceActiveFocus() })
    Rectangle { anchors.fill: parent; color: "#66000000"; opacity: life.progress; enabled: life.interactive; TapHandler { onTapped: Shell.close() } }
    Chamfer {
        id: surface; width: Math.min(540*Theme.textScale,win.width-24); height: Math.min(contents.implicitHeight+40,win.height-24)
        anchors.centerIn: parent; fillColor: Theme.surface; strokeColor: Theme.line; opacity: life.progress; enabled: life.interactive; focus: true
        Keys.onEscapePressed: Shell.close()
        Keys.onLeftPressed: win.step(-1)
        Keys.onRightPressed: win.step(1)
        TapHandler {}
        Column {
            id: contents; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 } spacing: 12
            Row { spacing: 8
                Button { text: "Previous"; onClicked: win.step(-1) }
                Button { text: Qt.formatDateTime(win.month,"MMMM yyyy"); onClicked: win.month=new Date(new Date().getFullYear(),new Date().getMonth(),1) }
                Button { text: "Next"; onClicked: win.step(1) }
            }
            Grid {
                width: parent.width; columns: 7; spacing: 4
                Repeater { model: ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]; Text { required property string modelData; width: (contents.width-24)/7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.textSecondary; font.pixelSize: Theme.secondarySize } }
                Repeater {
                    model: win.days
                    Button { required property var modelData; width: (contents.width-24)/7; text: String(modelData.getDate()); checked: modelData.toDateString()===win.selected.toDateString(); opacity: modelData.getMonth()===win.month.getMonth() ? 1 : 0.5; onClicked: win.selected=modelData }
                }
            }
            StatusView { width: parent.width; message: Qt.formatDateTime(win.selected,"dddd, d MMMM yyyy"); detail: "Local calendar. Use the arrows or buttons to change month." }
            Button { text: "Today"; onClicked: { win.selected=new Date(); win.month=new Date(new Date().getFullYear(),new Date().getMonth(),1) } }
            StatusView { width: parent.width; message: "Local time: "+Qt.formatDateTime(clock.date,"HH:mm:ss"); detail: "World clocks can be configured in Settings." }
            Repeater { model: WorldClocks.values; Text { required property var modelData; text: modelData.zone+" · "+modelData.time; color: Theme.textPrimary; font.pixelSize: Theme.bodySize } }
            Button { text: "Close"; onClicked: Shell.close() }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Seconds }
}
