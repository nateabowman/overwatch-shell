pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property string state: "idle"
    property string message: ""
    property string output: ""
    property string directory: Quickshell.env("HOME")+"/Videos/OVERWATCH"
    readonly property bool active: recorder.running
    function start() {
        if (active) return
        var screen = Shell.focusedScreen()
        if (!screen) { state="failure"; message="No screen is available"; return }
        output = directory+"/overwatch-"+Qt.formatDateTime(new Date(),"yyyyMMdd-HHmmss-zzz")+".mp4"
        recorder.command = ["python3",Qt.resolvedUrl("../scripts/recording.py").toString().replace("file://",""),output,screen.name]
        state="starting"; message=""; recorder.running=true; begun.restart()
    }
    function stop() { if (active && state!=="stopping") { state="stopping"; recorder.signal(2); stopDeadline.restart() } }
    Process {
        id: recorder
        stderr: StdioCollector { onStreamFinished: root.message=text.trim() }
        onStarted: begun.restart()
        onExited: (code,status) => { begun.stop(); stopDeadline.stop(); root.state = code===0 || (root.state==="stopping" && status===0) ? "success" : "failure"; if (root.state==="success") root.message="Saved to "+root.output; else if (!root.message) root.message="Recording failed ("+code+"). Check wf-recorder and compositor capture support." }
    }
    Timer { id: stopDeadline; interval: 10000; onTriggered: if (recorder.running) { root.state="failure"; root.message="Recorder did not finalize in time; stopping the owned process. Check the output before using it."; recorder.signal(15) } }
    Timer { id: begun; interval: 500; onTriggered: { if (recorder.running && root.state==="starting") root.state="recording"; else if (root.state==="starting") { root.state="failure"; root.message="Recorder could not start. Check wf-recorder." } } }
}
