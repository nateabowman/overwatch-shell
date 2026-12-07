import QtQuick
import Quickshell.Widgets
import qs.core

Item {
    id: root
    property string name: "Application"
    property alias source: image.source
    property int implicitSize: 20
    implicitWidth: implicitSize
    implicitHeight: implicitSize
    Rectangle { anchors.fill: parent; radius: 3; color: Theme.surfaceRaised; border.color: Theme.border; visible: image.status!==Image.Ready }
    Text { anchors.centerIn: parent; text: root.name.substring(0,1).toUpperCase() || "A"; font.family: Theme.plainFont; font.pixelSize: Math.max(1,root.implicitSize*0.65); color: Theme.textPrimary; visible: image.status!==Image.Ready }
    IconImage { id: image; anchors.fill: parent; implicitSize: root.implicitSize; visible: status===Image.Ready }
}
