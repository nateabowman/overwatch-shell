import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
Item {
    id:root
    property var screen:null
    property bool wallpaper:true
    Image { anchors.fill:parent;source:Qt.resolvedUrl("../assets/wallpaper.svg");fillMode:Image.PreserveAspectCrop;visible:root.wallpaper }
    Column {
        anchors { top:parent.top;left:parent.left;topMargin:84*Theme.scale;leftMargin:((Preferences.values.appearance.layout==="wide" ? 200 : 158)+32)*Theme.scale }
spacing:12;visible:root.wallpaper
        Heading { text:"NERV";font.pixelSize:96*Theme.scale }
        Label { text:"OPERATIONS DESKTOP\nMAGI / OBSERVATION SYSTEM";color:Theme.muted }
    }
    Rectangle {
        id:bar;anchors { top:parent.top;left:parent.left;right:parent.right }
height:52*Theme.scale;color:Theme.base;border.color:Theme.line
        RowLayout {
            anchors { fill:parent;margins:6 }
spacing:8
            Label { text:"MAGI";color:Theme.orange;font.family:Theme.heading;font.pixelSize:26*Theme.scale }
            Repeater { model:Windows.stations.slice(0,8);Button { required property var modelData;text:Windows.label(modelData.id);checkedStyle:Windows.active && Windows.active.wsId===modelData.id;onClicked:Windows.workspace(modelData.id) } }
            Label { Layout.fillWidth:true;text:Windows.active ? Windows.active.title : "NERV Operations";maximumLineCount:1;elide:Text.ElideRight }
            Repeater { model:Devices.tray;Button { required property var modelData;text:modelData.title || modelData.id;onClicked:if(!Magi.fixture)modelData.activate();onPressAndHold:if(!Magi.fixture && root.screen && modelData.hasMenu)modelData.display(root.screen,0,0) } }
            Label { text:Qt.formatDateTime(clock.date,"ddd  HH:mm");color:Theme.orange }
        }
    }
    Rectangle {
        anchors { top:bar.bottom;left:parent.left;bottom:parent.bottom }
width:Preferences.values.appearance.layout==="wide" ? 200*Theme.scale : 158*Theme.scale;color:Theme.base;border.color:Theme.line
        Flickable {
            anchors { fill:parent;margins:10 }
contentHeight:rail.implicitHeight;clip:true
            Column {
                id:rail;width:parent.width;spacing:10
                Label { text:"CONTROL RAIL";color:Theme.muted;font.pixelSize:10*Theme.scale }
                Repeater { model:[{label:"Launcher",page:"launcher"},{label:"Command Center",page:"overview"},{label:"Settings",page:"settings"},{label:"Notifications",page:"notifications"},{label:"Session",page:"session"}]
                    Button { required property var modelData;width:rail.width;text:modelData.label;checkedStyle:Magi.page===modelData.page;onClicked:Magi.open(modelData.page,root.screen) }
                }
                Rectangle { width:parent.width;height:2;color:Theme.orange }
                Repeater { model:[{name:"MELCHIOR",value:Telemetry.display(Telemetry.compute.cpu,v=>v.percent+"% CPU")},{name:"BALTHASAR",value:Telemetry.display(Telemetry.connectivity.interfaces,v=>v.filter(i=>i.state==="UP").length+" links up")},{name:"CASPER",value:Magi.secure ? "Secured" : "Session active"}]
                    Column { required property var modelData;width:rail.width;spacing:4
                        Heading { text:modelData.name;font.pixelSize:22*Theme.scale;width:parent.width }
                        Label { text:modelData.value;width:parent.width;font.pixelSize:12*Theme.scale;color:Theme.muted }
                    }
                }
                Button { width:parent.width;text:Magi.quiet ? "Quiet: On" : "Quiet: Off";onClicked:Magi.command("quiet","toggle") }
            }
        }
    }
    Rectangle {
        anchors { right:parent.right;bottom:parent.bottom;margins:16 }
width:Math.min(600,parent.width-200);height:failure.implicitHeight+24
        visible:Operations.state==="failure" || Preferences.failure!=="";color:Theme.panel;border.color:Theme.critical
        Label { id:failure;anchors { fill:parent;margins:12 }
color:Theme.critical;text:Preferences.failure || Operations.label+": "+Operations.message }
    }
    SystemClock { id:clock;precision:SystemClock.Minutes }
}
