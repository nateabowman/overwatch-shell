import QtQuick
import qs.core
import qs.services

// Toggle tile: a caption, a state line, and an on/off fill.
FocusScope {
    id: root
    property string title: ""
    property bool on: false
    property color tone: Theme.teal
    signal tapped()
    implicitHeight: Math.max(46, Theme.controlHeight)
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.45
    onActiveFocusChanged: {
        if (!activeFocus) return
        var item = parent
        while (item) {
            if (item instanceof Flickable) {
                var viewport = item as Flickable
                var point = root.mapToItem(viewport.contentItem, 0, 0)
                if (point.y < viewport.contentY) viewport.contentY = point.y
                else if (point.y + root.height > viewport.contentY + viewport.height) viewport.contentY = point.y + root.height - viewport.height
                break
            }
            item = item.parent
        }
    }
    Accessible.role: Accessible.CheckBox
    Accessible.name: title + ": " + state
    Accessible.checked: on
    Accessible.onPressAction: if (enabled) tapped()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.tapped(); event.accepted = true
        }
    }
    Rectangle { anchors.fill: parent; color: "transparent"; border.width: 2; border.color: Theme.focusRing; visible: root.activeFocus }

    Chamfer {
        anchors.fill: parent
        cut: 7; tr: false; bl: false
        fillColor: root.on ? Qt.rgba(root.tone.r, root.tone.g, root.tone.b, hover.hovered ? 0.34 : 0.24) : (hover.hovered ? Theme.fill : "transparent")
        strokeColor: root.on ? root.tone : Theme.faint
    }
    Column {
        anchors { left: parent.left; leftMargin: 11; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Label { text: root.title; color: root.on ? Theme.white : Theme.text; width: parent.width; elide: Text.ElideRight }
        Text {
            text: root.state
            color: root.on ? root.tone : Theme.muted
            width: parent.width; elide: Text.ElideRight
            font.family: Theme.mono; font.pixelSize: Theme.secondarySize
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) Shell.fx("hover") }
    TapHandler { onTapped: { root.forceActiveFocus(); Shell.fx("click"); root.tapped() } }
}
