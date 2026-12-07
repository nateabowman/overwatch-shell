import QtQuick
import qs.core

// Segmented level control. Drag or click to set; emits moved(value 0..1).
FocusScope {
    id: root
    property real value: 0
    property color tone: Theme.teal
    property int segments: 28
    signal moved(real value)
    implicitHeight: Theme.controlHeight
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true
    property string accessibleName: "Level"
    Accessible.role: Accessible.Slider
    Accessible.name: accessibleName
    Accessible.description: Math.round(value * 100) + "%"
    Keys.onPressed: event => {
        var next = root.value
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) next -= 0.05
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) next += 0.05
        else if (event.key === Qt.Key_Home) next = 0
        else if (event.key === Qt.Key_End) next = 1
        else return
        root.moved(Math.max(0, Math.min(1, next))); event.accepted = true
    }
    Rectangle { anchors.fill: parent; anchors.margins: -3; color: "transparent"; border.color: Theme.focusRing; border.width: 2; visible: root.activeFocus }

    Row {
        id: row
        anchors.fill: parent
        spacing: 2
        Repeater {
            model: root.segments
            Rectangle {
                required property int index
                width: (row.width - (root.segments - 1) * row.spacing) / root.segments
                height: row.height
                radius: Theme.stealth ? 2 : 0
                color: index < Math.round(root.value * root.segments) ? root.tone : Theme.faint
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function set(x) { root.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: mouse => { root.forceActiveFocus(); set(mouse.x) }
        onPositionChanged: mouse => { if (pressed) set(mouse.x) }
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.04 : -0.04))))
    }
}
