pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "WindowModel.js" as Reducer
Singleton {
    id:root
    property var list: []
    property var order: []
    property var active: null
    property var stations: [{id:1,name:"1"}]
    property string focusedMonitor:""
    property string error: ""
    readonly property string tool: Quickshell.shellDir+"/scripts/action.py"
    function act(action,address,station) { var args=["python3",tool,action,address];if (station!==undefined) args.push(String(station));Operations.run("Window "+action,args) }
    function workspace(id) { Operations.run("Station",["python3",tool,"workspace",String(id)]) }
    function label(id) { return Preferences.values.stations.labels[String(id)] || "Station "+id }
    Timer { interval:1000; repeat:true; running:!Magi.fixture; triggeredOnStart:true; onTriggered:if (!worker.running) worker.running=true }
    Process {
        id:worker; command:["hyprctl","-j","clients"]
        stdout:StdioCollector { onStreamFinished:{ try { var next=Reducer.snapshot(JSON.parse(text),root.order);root.order=next.order;root.active=next.active;if (JSON.stringify(root.list)!==next.signature) root.list=next.list;root.error="" } catch(e){ root.error="Window discovery unavailable" } } }
        onExited:(code,status)=>{if (code!==0) root.error="Hyprland unavailable"; if (!workspaces.running) workspaces.running=true }
    }
    Process { id:monitors;command:["hyprctl","-j","monitors"];stdout:StdioCollector { onStreamFinished:{try { var focused=JSON.parse(text).find(m=>m.focused);if(focused)root.focusedMonitor=focused.name } catch(e){} } } }
    Process { id:workspaces;onExited:if(!monitors.running)monitors.running=true;command:["hyprctl","-j","workspaces"]; stdout:StdioCollector { onStreamFinished:{try { root.stations=JSON.parse(text).filter(w=>w.id>0).sort((a,b)=>a.id-b.id) } catch(e){} } } }
}
