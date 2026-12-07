import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.services
Scope {
    Process {
        id:guard;command:["python3",Quickshell.shellDir+"/scripts/sleep_guard.py"];running:!Magi.fixture
        stdout:SplitParser { onRead:line=>{try {var status=JSON.parse(line);Magi.sleepGuard=status.event==="error" ? status.error : status.event;if(status.event==="error"){Operations.state="failure";Operations.label="Sleep guard";Operations.message=status.error}}catch(e){Magi.sleepGuard="Malformed guard response"}} }
        onExited:(code,status)=>Magi.sleepGuard="Unavailable (worker exit "+code+")"
    }
    readonly property bool armed:Preferences.ready && Preferences.values.idle.enabled && !Magi.caffeine
    IdleMonitor { enabled:armed;timeout:Preferences.values.idle.lockAfter;respectInhibitors:true;onIsIdleChanged:if(isIdle && !Magi.locked)Magi.command("lock","") }
    IdleMonitor { enabled:armed;timeout:Preferences.values.idle.offAfter;respectInhibitors:true;onIsIdleChanged:if(!isIdle || Magi.secure)Operations.run("Display power",["hyprctl","dispatch","hl.dsp.dpms({ action = \""+(isIdle ? "disable" : "enable")+"\" })"]) }
    IdleMonitor { enabled:armed;timeout:Preferences.values.idle.sleepAfter;respectInhibitors:true;onIsIdleChanged:if(isIdle){Magi.suspendPending=true;if(Magi.secure){Magi.suspendPending=false;Operations.run("Suspend",["systemctl","suspend"])}else Magi.command("lock","")} }
}
