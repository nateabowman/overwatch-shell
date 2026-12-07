import QtQuick
import qs.core

Column {
    id: root
    property string message: ""
    property string detail: ""
    property bool failure: false
    spacing: Theme.unit
    Text {
        width: parent.width
        text: root.message; wrapMode: Text.WordWrap; textFormat: Text.PlainText
        color: root.failure ? Theme.error : Theme.textPrimary
        font.family: Theme.plainFont; font.pixelSize: Theme.bodySize
    }
    Text {
        width: parent.width
        text: root.detail; wrapMode: Text.WordWrap; textFormat: Text.PlainText
        color: Theme.textSecondary
        font.family: Theme.plainFont; font.pixelSize: Theme.secondarySize
        visible: text.length > 0
    }
}
