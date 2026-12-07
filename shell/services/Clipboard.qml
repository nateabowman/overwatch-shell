pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var entries: []
    property var preview: ({text:"",image:""})
    property string message: ""
    property bool pending: false
    property bool available: false
    property var queue: []
    property int token: 0
    signal copied()
    function request(action, id, confirmed) {
        if (action === "preview") {
            token++
            queue = queue.filter(item => item.action !== "preview")
        }
        queue = queue.concat([{action:action,id:id || "",confirmed:!!confirmed,token:token}])
        pump()
    }
    function pump() {
        if (!available || pending || !queue.length) return
        var item = queue[0]; queue = queue.slice(1)
        pending = true
        worker.write(JSON.stringify(item)+"\n")
    }
    function refresh() { request("list") }
    function writeText(text) {
        queue = queue.concat([{action:"write",text:text,token:token}])
        message = "Copying…"
        pump()
    }
    function inspect(id) { preview = {text:"",image:""}; request("preview",id) }
    function retry() { if (!worker.running) worker.running = true; else refresh() }
    Process {
        id: worker
        command: ["python3",Qt.resolvedUrl("../scripts/clipboard.py").toString().replace("file://","")]
        stdinEnabled: true
        running: true
        onStarted: { root.available = true; root.pump() }
        stdout: SplitParser {
            onRead: line => {
                try {
                    var reply = JSON.parse(line)
                    root.pending = false
                    root.message = reply.message || ""
                    if (reply.entries) root.entries = reply.entries
                    if (reply.preview && reply.token === root.token) root.preview = reply.preview
                    if (reply.ok && (reply.action === "copy" || reply.action === "write")) root.copied()
                    if (reply.ok && ["pin","delete","clear"].indexOf(reply.action)>=0) root.refresh()
                    root.pump()
                } catch (error) { root.message = "Clipboard worker returned invalid data"; root.pending = false }
            }
        }
        onExited: (code,status) => { root.available = false; root.pending = false; root.queue = []; root.message = "Clipboard service unavailable ("+code+"). Check cliphist and wl-copy, then retry." }
    }
}
