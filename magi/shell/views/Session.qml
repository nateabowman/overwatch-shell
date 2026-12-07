import QtQuick
import qs.core
import qs.services
Column {
    id:root;spacing:14
    property string confirm:""
    Heading { text:"SESSION CONTROL" }
    Label { width:parent.width;text:"Lock before leaving your station. Suspend waits for the compositor to confirm a secure lock." }
    Button { text:"Lock";onClicked:Magi.command("lock","") }
    Button { text:"Suspend";onClicked:{Magi.suspendPending=true;Magi.command("lock","")} }
    Flow { width:parent.width;spacing:8
        Repeater { model:["logout","reboot","poweroff"];Button { required property string modelData;text:modelData;onClicked:root.confirm=modelData } }
    }
    Label { visible:root.confirm!=="";text:"Confirm "+root.confirm+"? Save your work first." }
    Button { visible:root.confirm!=="";text:"Confirm "+root.confirm;onClicked:{Devices.action("Session "+root.confirm,[root.confirm]);root.confirm=""} }
    Button { visible:root.confirm!=="";text:"Cancel";onClicked:root.confirm="" }
}
