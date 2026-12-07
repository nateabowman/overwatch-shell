import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.core
import qs.services
import "../auth" as Auth
Scope {
    id:root
    property string message:"Start authentication"
    function begin() { if (!pam.active && !pam.start()) message="PAM unavailable; use another VT for recovery" }
    Connections { target:Magi;function onLockRequested(){if(Magi.fixture)return;Magi.close();Magi.locked=true;lock.locked=true;root.message="Start authentication"} }
    PamContext {
        id:pam;config:"login"
        onPamMessage:root.message=message
        onError:error=>root.message="Authentication backend error: "+error
        onCompleted:result=>{
            if(result===PamResult.Success){lock.locked=false;Magi.locked=false;Magi.secure=false;Magi.suspendPending=false;root.message="Start authentication"}
            else root.message="Authentication failed. Start authentication to retry."
            root.clearFields()
        }
    }
    signal clearFields()
    WlSessionLock {
        id:lock
        onSecureChanged:{Magi.secure=secure;if(secure && Magi.suspendPending){Magi.suspendPending=false;Operations.run("Suspend",["systemctl","suspend"])} }
        WlSessionLockSurface {
            id:surface;color:Theme.base
            Auth.AuthForm {
                id:form;anchors.fill:parent;lockMode:true;textScale:Theme.scale
                active:pam.active;responseRequired:pam.responseRequired;responseVisible:pam.responseVisible;message:root.message
                onBegin:root.begin()
                onSubmit:response=>{root.clearFields();pam.respond(response)}
                onCancel:{pam.abort();root.message="Authentication cancelled. Session remains locked."}
                Connections { target:root;function onClearFields(){form.clear()} }
            }
        }
    }
    Timer { interval:5000;running:Magi.suspendPending;onTriggered:{Magi.suspendPending=false;Operations.state="failure";Operations.label="Suspend";Operations.message="Lock confirmation timed out; suspend cancelled"} }
}
