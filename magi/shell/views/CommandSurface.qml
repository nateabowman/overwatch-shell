import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
Rectangle {
    id:root
    property bool controls:true
    color:Theme.base
    focus:true
    Keys.onEscapePressed:Magi.close()
    ColumnLayout {
        anchors { fill:parent;margins:24 }
spacing:12
        RowLayout {
            Label { text:"NERV / MAGI";color:Theme.orange;Layout.fillWidth:true }
            Button { text:"Close";onClicked:Magi.close() }
        }
        RowLayout {
            Layout.fillWidth:true;Layout.fillHeight:true;spacing:20
            Loader {
                id:main;Layout.fillWidth:true;Layout.fillHeight:true
                source:({launcher:"Launcher.qml",overview:"Overview.qml",settings:"Settings.qml",notifications:"NotificationList.qml",session:"Session.qml",diagnostics:"Diagnostics.qml"})[Magi.page] || ""
                onLoaded:{if(Magi.page==="overview")item.controls=Qt.binding(()=>root.controls);item.forceActiveFocus()}
            }
            Flickable {
                visible:Magi.page==="overview" && root.width>=1100*Theme.scale
                Layout.preferredWidth:320*Theme.scale;Layout.fillHeight:true;clip:true;contentHeight:dashboard.implicitHeight
                Dashboard { id:dashboard;width:parent.width }
            }
        }
        Loader { visible:Magi.page==="overview" && root.width<1100*Theme.scale;Layout.fillWidth:true;Layout.preferredHeight:visible ? Math.min(220,root.height/3) : 0;sourceComponent:Component { Flickable { clip:true;contentHeight:compact.implicitHeight;Dashboard { id:compact;width:parent.width } } } }
        Label { Layout.fillWidth:true;visible:Operations.state==="failure" || Preferences.failure!=="";text:Preferences.failure || Operations.label+": "+Operations.message;color:Theme.critical }
    }
}
