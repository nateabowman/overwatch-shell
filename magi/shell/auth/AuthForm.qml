import QtQuick
import "core" as Core
Rectangle {
    id:root
    property real textScale:1
    onTextScaleChanged:Core.Theme.scale=textScale
    Component.onCompleted:Core.Theme.scale=textScale
    property bool lockMode:false
    property bool available:true
    property bool active:false
    property bool responseRequired:false
    property bool responseVisible:false
    property bool failed:false
    property string message:"Enter your username"
    signal begin(string username)
    signal submit(string response)
    signal cancel()
    function clear(){credential.text=""}
    color:"#0c0d0e"
    onResponseRequiredChanged:{clear();if(responseRequired)credential.forceActiveFocus()}
    Flickable {
        anchors.fill:parent;clip:true;contentHeight:Math.max(root.height,form.implicitHeight+48)
    Column {
        id:form;x:(root.width-width)/2;y:Math.max(24,(root.height-implicitHeight)/2);width:Math.min(540*root.textScale,root.width-48);spacing:18
        Core.Diagram { width:Math.min(260,root.height/3);height:Math.min(200,root.height/4);title:root.lockMode ? "CASPER" : "MAGI" }
        Core.Heading { text:root.lockMode ? "SESSION LOCKED" : "NERV / SESSION ACCESS";width:parent.width }
        Core.Label { width:parent.width;text:root.message;color:root.failed ? "#ef5550" : "#f4eee3" }
        Core.Field { id:user;width:parent.width;visible:!root.lockMode;placeholderText:"Username";enabled:!root.active && root.available;onAccepted:if(start.enabled)root.begin(text.trim()) }
        Core.Button { id:start;text:root.lockMode ? "Start authentication" : "Sign in";enabled:!root.active && root.available && (root.lockMode || user.text.trim()!=="");onClicked:root.begin(user.text.trim()) }
        Core.Field {
            id:credential;width:parent.width;visible:root.active;enabled:root.responseRequired
            placeholderText:root.responseRequired ? root.message : "Waiting for authentication"
            echoMode:root.responseVisible ? TextInput.Normal : TextInput.Password
            onAccepted:{if(!root.responseRequired)return;var response=text;text="";root.submit(response);response=""}
            Keys.onEscapePressed:{text="";root.cancel()}
        }
        Core.Button { text:"Cancel authentication";enabled:root.active;onClicked:{root.clear();root.cancel()} }
        Core.Label { text:root.lockMode ? "Enter submits · Escape cancels authentication\nSession remains locked until PAM succeeds." : "Session: Hyprland · Enter submits authentication prompts";width:parent.width;color:"#b7afa1" }
    }
    }
}
