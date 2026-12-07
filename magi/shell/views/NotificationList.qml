import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
ColumnLayout {
    id:root
    property bool popup:false
    Heading { text:root.popup ? "INCOMING" : "NOTIFICATION HISTORY" }
    Button { visible:!root.popup;text:"Clear history";onClicked:Notifications.clear() }
    ListView {
        id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:10;model:Magi.locked ? [] : root.popup ? Notifications.popups : Notifications.history.slice().reverse()
        delegate:Rectangle {
            required property var modelData
            width:list.width;height:column.implicitHeight+24;color:Theme.panel;border.color:modelData.urgency===2 ? Theme.critical : Theme.line
            Column {
                id:column;anchors { left:parent.left;right:parent.right;top:parent.top;margins:12 }
spacing:8
                Label { width:parent.width;text:modelData.appName+" · "+modelData.summary;font.bold:true }
                Label { width:parent.width;text:modelData.body }
                Flow {
                    width:parent.width;spacing:6
                    Repeater { model:modelData.actions;Button { required property var modelData;text:modelData.text;onClicked:if(!Magi.locked && !Magi.fixture)modelData.invoke() } }
                    Button { text:"Dismiss";onClicked:Notifications.dismiss(column.parent.modelData) }
                }
            }
        }
    }
    Label { visible:!(root.popup ? Notifications.popups.length : Notifications.history.length);text:"No notifications" }
}
