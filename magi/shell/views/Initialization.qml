import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
Rectangle {
    color:Theme.base
    ColumnLayout {
        anchors { fill:parent;margins:32 }
spacing:20
        Heading { text:"NERV / OPERATIONS INITIALIZATION";font.pixelSize:42*Theme.scale;Layout.fillWidth:true }
        Label { text:"Service discovery · optional devices never block desktop readiness";color:Theme.muted;Layout.fillWidth:true }
        Flow {
            Layout.fillWidth:true;Layout.fillHeight:true;spacing:16
            Repeater {
                model:[{name:"MELCHIOR",state:Telemetry.compute,caption:"Resource sampler"},{name:"BALTHASAR",state:Telemetry.connectivity,caption:"Link observer"},{name:"CASPER",state:Telemetry.session,caption:"Session discovery"}]
                Rectangle {
                    required property var modelData
                    width:Math.max(220,(parent.width-32)/3);height:Math.min(360,parent.height);color:Theme.panel;border.color:Theme.orange
                    Column {
                        anchors { fill:parent;margins:20 }
spacing:18
                        Diagram { width:parent.width;height:140;title:modelData.name }
                        Label { width:parent.width;text:modelData.caption }
                        Label { width:parent.width;text:Object.keys(modelData.state).length ? Object.keys(modelData.state).map(k=>k+" / "+(modelData.state[k].available ? "Observed" : "Unavailable")).join("\n") : "Discovery pending";color:Theme.muted }
                    }
                }
            }
        }
        RowLayout {
            Button { text:"Skip";onClicked:Magi.initializing=false }
            Button { text:"Disable on start";onClicked:{Preferences.set("initialization","enabled",false);Magi.initializing=false} }
            Label { text:"Desktop opens within four seconds";color:Theme.muted;Layout.fillWidth:true }
        }
    }
}
