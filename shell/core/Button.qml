import QtQuick
import qs.core
import qs.services

FocusScope {
    id: root
    property string text: ""
    property bool checked: false
    property bool destructive: false
    signal clicked()
    function activate() { if (enabled) { Shell.fx("click"); clicked() } }
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) {
        var ancestor=parent
        while (ancestor) {
            if (ancestor instanceof Flickable) {
                var viewport = ancestor as Flickable
                var point=mapToItem(viewport.contentItem,0,0)
                viewport.contentY=Math.max(0,Math.min(Math.max(0,viewport.contentHeight-viewport.height),point.y<viewport.contentY ? point.y : Math.max(viewport.contentY,point.y+height-viewport.height)))
                break
            }
            ancestor=ancestor.parent
        }
    }
    implicitWidth: caption.implicitWidth + 24
    implicitHeight: Theme.controlHeight
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: activate()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            activate()
            event.accepted = true
        }
    }
    Chamfer {
        anchors.fill: parent
        cut: 6; tr: false; bl: false
        fillColor: root.checked || hover.hovered ? Theme.interactionFill : Theme.surfaceRaised
        strokeWidth: root.activeFocus ? 2 : 1
        strokeColor: root.activeFocus ? Theme.focusRing : root.destructive ? Theme.error : Theme.border
        opacity: root.enabled ? 1 : 0.45
        Behavior on fillColor { ColorAnimation { duration: Theme.feedbackDuration } }
    }
    Text {
        id: caption
        anchors.centerIn: parent
        width: Math.max(0, root.width - 24)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.text
        color: root.destructive ? Theme.error : Theme.textPrimary
        font.family: Theme.label
        font.letterSpacing: Theme.stealth ? 0 : 0.5
        font.pixelSize: Theme.bodySize
        textFormat: Text.PlainText
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered && root.enabled) Shell.fx("hover") }
    TapHandler { onTapped: { root.forceActiveFocus(); root.activate() } }
}
