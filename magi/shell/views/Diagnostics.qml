import QtQuick
import qs.core
import qs.services
Flickable {
    id:root;contentHeight:column.implicitHeight;clip:true
    Column { id:column;width:root.width;spacing:16
        Heading { text:"OBSERVATION LOG" }
        Label { width:parent.width;text:"Preferences: "+Preferences.status+"\n"+Preferences.path+"\nOperations: "+Operations.state+" / "+Operations.message+"\nWindows: "+(Windows.error || "Available")+"\nTelemetry: "+(Telemetry.error || "Worker responsive") }
        Button { text:"Retry preferences";onClicked:Preferences.retry() }
        Button { text:"Refresh discovery";onClicked:Telemetry.discover() }
        Repeater { model:[Telemetry.compute,Telemetry.connectivity,Telemetry.devices,Telemetry.session]
            Label { required property var modelData;width:column.width;text:Object.keys(modelData).map(k=>k+": "+(modelData[k].available ? "Observed "+new Date(modelData[k].observedAt*1000).toISOString() : "Unavailable: "+modelData[k].error)).join("\n") }
        }
        Label { width:parent.width;text:"PAM, greetd, live previews, hotplug and suspend must pass the VM acceptance procedure before daily use. A crashed session lock stays locked; recover using a separate VT." }
    }
}
