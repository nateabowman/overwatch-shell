pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property var monitors: []
    property string state: "idle"
    property string message: ""
    property bool trial: false
    property int remaining: 0
    property bool available: false
    property var queue: []
    readonly property bool pending: state === "pending"
    function request(value) { queue=queue.concat([value]); pump() }
    function pump() { if (!available || pending || !queue.length) return; state="pending"; var next=queue[0]; queue=queue.slice(1); worker.write(JSON.stringify(next)+"\n") }
    function retry() { if (!worker.running) worker.running=true; refresh() }
    function refresh() { request({action:"query"}) }
    function confirm() { request({action:"confirm"}) }
    function revert() { request({action:"revert"}) }
    function apply(output,mode,scale) { request({action:"apply",output:output,mode:mode,scale:scale}) }
    Connections { target: Preferences; function onCompleted(action,success) {
        if (success && (action==="import" || (action==="reset" && Preferences.inFlight && Preferences.inFlight.section==="workspaces"))) root.request({action:"windowMode",mode:Preferences.workspaces.newWindowMode})
    } }
    Process {
        id: worker
        command: ["python3",Qt.resolvedUrl("../scripts/displays.py").toString().replace("file://","")]
        stdinEnabled: true; running: true
        onStarted: { root.available=true; root.pump() }
        stdout: SplitParser { onRead: line => {
            try {
                var reply=JSON.parse(line); root.state=reply.ok ? "success" : "failure"; root.message=reply.message || "Updated"
                if (reply.ok && reply.windowMode) Preferences.set("workspaces","newWindowMode",reply.windowMode)
                if (reply.monitors) root.monitors=reply.monitors
                if (reply.trial) { root.trial=true; root.remaining=15 }
                else if (!reply.pending) root.trial=false
            } catch (error) { root.state="failure"; root.message="Invalid display worker response" }
            root.pump()
        } }
        onExited: (code,status) => { root.available=false; root.state="failure"; root.message="Display worker stopped. Any unconfirmed trial reverts independently." }
    }
    Timer { interval: 1000; repeat: true; running: root.trial; onTriggered: { root.remaining--; if (root.remaining<=0) { root.trial=false; root.message="Display trial expired and reverted"; root.refresh() } } }
}
