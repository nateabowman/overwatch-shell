import QtQuick
import QtQuick.Controls
Button {
    id:root
    property bool checkedStyle:false
    implicitHeight:Math.max(38,contentItem.implicitHeight+16)
    implicitWidth:contentItem.implicitWidth+24
    Accessible.name:text
    contentItem:Text { text:root.text; color:root.enabled ? Theme.text : Theme.muted; font.family:Theme.mono; font.pixelSize:Theme.body; horizontalAlignment:Text.AlignHCenter; verticalAlignment:Text.AlignVCenter; textFormat:Text.PlainText; elide:Text.ElideRight }
    background:Rectangle { color:root.down || root.checkedStyle ? "#56351e" : root.hovered ? "#2d251d" : Theme.panel; border.color:root.activeFocus || root.checkedStyle ? Theme.orange : Theme.line; border.width:root.activeFocus ? 2 : 1; radius:2 }
}
