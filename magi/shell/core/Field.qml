import QtQuick
import QtQuick.Controls
TextField {
    color:Theme.text; font.family:Theme.mono; font.pixelSize:Theme.body; implicitHeight:44*Theme.scale
    placeholderTextColor:Theme.muted; selectByMouse:true
    background:Rectangle { color:Theme.base; border.color:parent.activeFocus ? Theme.orange : Theme.line; radius:2 }
}
