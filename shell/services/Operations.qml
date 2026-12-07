pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string state: "idle"
    property string label: ""
    property string message: ""
    property var lastArguments: []
    property var queue: []
    readonly property bool pending: state === "pending"
    signal completed(string label, bool success)
    function run(name, args) {
        if (!args.length) return false
        if (pending) { queue = queue.filter(item => item.label !== name).concat([{label:name,args:args.slice()}]); return true }
        label = name; lastArguments = args.slice(); state = "pending"; message = ""
        worker.command = args
        worker.output=""; worker.errors=""
        worker.running = true
        deadline.restart()
        return true
    }
    function retry() { return run(label,lastArguments) }
    function cancel() { queue=[]; state="cancelled"; message="Cancelled"; deadline.stop(); worker.running=false }
    Timer { id: deadline; interval: 30000; onTriggered: { root.state="failure"; root.message="Operation timed out; retry is available"; worker.running=false; root.queue=[]; root.completed(root.label,false) } }
    Process {
        id: worker
        property string output: ""
        property string errors: ""
        onStarted: { output = ""; errors = "" }
        stdout: SplitParser { onRead: line => worker.output = (worker.output + line + "\n").slice(-16384) }
        stderr: SplitParser { onRead: line => worker.errors = (worker.errors + line + "\n").slice(-16384) }
        onExited: (code,status) => {
            var expired=root.state==="failure" && root.message.indexOf("timed out")>=0
            deadline.stop()
            if (expired) return
            if (root.state === "cancelled") return
            root.state = code === 0 && status === 0 ? "success" : "failure"
            root.message = worker.errors.trim() || worker.output.trim() || (root.state === "success" ? "Completed" : "Command failed ("+code+")")
            root.completed(root.label,root.state === "success")
            if (root.queue.length) { var next = root.queue[0]; root.queue = root.queue.slice(1); Qt.callLater(() => { if (root.pending) root.queue=[next].concat(root.queue); else root.run(next.label,next.args) }) }
        }
    }
}
