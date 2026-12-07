//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "core" as Core
ShellRoot {
    id:root
    property string message:Greetd.available ? "Enter your username" : "greetd socket unavailable"
    property bool responding:false
    property bool echo:false
    property bool authenticating:false
    property bool failed:false
    signal clearCredentials()
    Connections {
        target:Greetd
        function onAuthMessage(message,error,responseRequired,echoResponse){root.message=message;root.failed=error;root.responding=responseRequired;root.echo=echoResponse;root.clearCredentials()}
        function onAuthFailure(message){root.message=message;root.failed=true;root.authenticating=false;root.responding=false;root.clearCredentials()}
        function onError(error){root.message=error;root.failed=true;root.responding=false;root.authenticating=false;root.clearCredentials()}
        function onReadyToLaunch(){root.clearCredentials();Greetd.launch(["Hyprland"])}
    }
    Variants {
        model:Quickshell.screens
        PanelWindow {
            required property var modelData
            screen:modelData;anchors { top:true;bottom:true;left:true;right:true }
color:"#0c0d0e"
            WlrLayershell.layer:WlrLayer.Overlay;WlrLayershell.keyboardFocus:WlrKeyboardFocus.Exclusive
            AuthForm {
                id:form;anchors.fill:parent
                available:Greetd.available;active:root.authenticating;responseRequired:root.responding;responseVisible:root.echo;message:root.message;failed:root.failed
                onBegin:username=>{root.failed=false;root.authenticating=true;Greetd.createSession(username)}
                onSubmit:response=>{root.clearCredentials();root.responding=false;Greetd.respond(response)}
                onCancel:{Greetd.cancelSession();root.responding=false;root.authenticating=false;root.message="Authentication cancelled"}
                Connections { target:root;function onClearCredentials(){form.clear()} }
            }
        }
    }
}
