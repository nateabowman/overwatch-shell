pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property var compute: ({})
    property var connectivity: ({})
    property var devices: ({})
    property var session: ({})
    property string error: ""
    property bool busy: false
    property var queue: []
    property double now: Date.now()/1000
    function display(reading, formatter) {
        if (!reading || !reading.available) return "Unavailable"
        var text=formatter ? formatter(reading.value) : String(reading.value)
        return text + (now-reading.observedAt>6 ? " [stale]" : "")
    }
    function request(action) {
        if (Magi.fixture) return
        if (queue.indexOf(action)<0) queue=queue.concat([action])
        pump()
    }
    function pump() { if (!busy && worker.running && queue.length) { busy=true; var action=queue[0];queue=queue.slice(1);worker.write(JSON.stringify({action:action})+"\n") } }
    function discover() { request("discover") }
    Timer { interval:2000; running:!Magi.fixture; repeat:true; triggeredOnStart:true; onTriggered:{ root.now=Date.now()/1000;root.request("sample") } }
    Process {
        id:worker; command:["python3",Quickshell.shellDir+"/scripts/telemetry.py"]; running:!Magi.fixture; stdinEnabled:true
        onStarted:{ root.request("discover");root.pump() }
        stdout:SplitParser { onRead:line=>{ try { var data=JSON.parse(line); if (!data.ok) root.error=data.error;else { for (var key of ["compute","connectivity","devices","session"]) if (data[key]) root[key]=data[key];root.error="" } } catch(e){ root.error="Malformed observation: "+e } root.busy=false;root.pump() } }
        onExited:(code,status)=>{ root.busy=false;root.error="Telemetry worker stopped ("+code+")" }
    }
}
