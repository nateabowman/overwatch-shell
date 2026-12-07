import QtQuick
import qs.core

FocusScope {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property string label: placeholder
    property bool secret: false
    signal accepted()
    implicitWidth: 260
    implicitHeight: Theme.controlHeight
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) input.forceActiveFocus()
    Chamfer {
        anchors.fill: parent; cut: 5; tr: false; bl: false
        fillColor: Theme.surfaceRaised
        strokeWidth: input.activeFocus ? 2 : 1
        strokeColor: input.activeFocus ? Theme.focusRing : Theme.border
    }
    Text {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        text: root.placeholder
        color: Theme.textSecondary
        font.family: Theme.plainFont; font.pixelSize: Theme.bodySize
        visible: !input.text.length && !input.activeFocus
        textFormat: Text.PlainText
    }
    TextInput {
        id: input
        anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        clip: true
        color: Theme.textPrimary
        font.family: Theme.plainFont; font.pixelSize: Theme.bodySize
        selectionColor: Theme.interaction
        selectedTextColor: Theme.base
        Accessible.name: root.label
        onAccepted: root.accepted()
    }
}
