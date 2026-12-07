import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services
Item {
    id:root
    property string address:""
    property bool capturing:true
    readonly property var toplevel:Hyprland.toplevels.values.find(t=>"0x"+t.address===address)
    ScreencopyView { id:copy;anchors.fill:parent;captureSource:root.visible && root.capturing && !Magi.locked && root.toplevel ? root.toplevel.wayland : null;live:root.visible && root.capturing && !Magi.locked;constraintSize:Qt.size(width,height) }
    Label { anchors.centerIn:parent;text:"Preview unavailable";color:Theme.muted;visible:!copy.hasContent }
}
