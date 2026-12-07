pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property bool active: Shell.open==="control" || (Shell.open==="settings" && Shell.settingsPage==="Network")
    property bool wifiOn: false
    property var networks: []
    property var saved: []
    property string state: "idle"
    property string message: ""
    property int generation: 0
    property var job: null
    property var lastRequest: null
    signal authenticationRequested(var network)
    readonly property bool pending: state === "pending"
    function run(request) {
        if (pending) return false
        state = "pending"; message = ""; lastRequest = request.action === "connect" ? {action:"connect",ssid:request.ssid,device:request.device,security:request.security} : request
        generation++
        job = task.createObject(root,{request:request,token:generation})
        job.running = true
        return true
    }
    function refresh() { if (!pending) run({action:"query"}) }
    function cancel() { if (job) { job.running = false; state = "cancelled"; message = "Cancelled" } }
    function retry() {
        if (!lastRequest) return
        if (lastRequest.action==="connect") {
            Shell.settingsPage="Network"
            if (Shell.open!=="settings") Shell.toggle("settings")
            state="idle"; message=""
            authenticationRequested(lastRequest)
        } else run(lastRequest)
    }
    onActiveChanged: if (active) refresh()
    Timer { interval: 10000; running: root.active; repeat: true; onTriggered: root.refresh() }
    Component {
        id: task
        Process {
            id: process
            property var request
            property int token
            property bool responded: false
            command: ["python3",Qt.resolvedUrl("../scripts/network.py").toString().replace("file://","")]
            stdinEnabled: true
            onStarted: { write(JSON.stringify(request)+"\n"); request = {action:request.action} }
            stdout: StdioCollector {
                onStreamFinished: {
                    if (process.token!==root.generation) return
                    try {
                        var result = JSON.parse(text)
                        if (root.state === "cancelled") return
                        process.responded = true
                        root.state = result.ok ? "success" : "failure"
                        root.message = result.message || "Updated"
                        if (result.networks) { root.networks = result.networks; root.saved = result.saved; root.wifiOn = result.wifiOn }
                    } catch (error) { root.state = "failure"; root.message = "Network worker failed. Check python3 and nmcli." }
                }
            }
            onExited: (code,status) => {
                if (token!==root.generation) { destroy(); return }
                var action = request.action
                if (!responded && root.state !== "cancelled") { root.state = "failure"; root.message = "Network worker stopped ("+code+")" }
                root.job = null
                if (responded && root.state === "success" && action !== "query") Qt.callLater(root.refresh)
                destroy()
            }
        }
    }
}
