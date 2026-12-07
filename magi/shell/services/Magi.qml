pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property bool fixture: Quickshell.env("MAGI_FIXTURE") === "1"
    property string page: ""
    property string monitorName: ""
    property bool locked: false
    property bool secure: false
    property bool caffeine: false
    property string sleepGuard:"Discovery pending"
    property bool suspendPending: false
    property bool initializing: true
    property bool quiet: Preferences.values.notifications.quiet
    signal lockRequested()
    signal stopRequested()
    function close() { page="" }
    function open(name, screen) {
        if (locked) return
        monitorName=screen ? screen.name : Windows.focusedMonitor
        page=page===name ? "" : name
        if (name==="overview" || name==="settings") Telemetry.discover()
    }
    function route(screens) {
        if (!screens.length) return null
        return screens.find(s=>s.name===monitorName) || screens[0]
    }
    function command(action, value) {
        if (action!=="quiet" && value!=="") return "ERROR: unexpected arguments"
        if (locked && ["lock","status"].indexOf(action)<0) return "ERROR: session locked"
        if (["launcher","overview","settings","notifications","session","diagnostics"].indexOf(action)>=0) { open(action,null);return "OK" }
        if (action==="quiet" && ["on","off","toggle"].indexOf(value)>=0) {
            return Preferences.set("notifications","quiet",value==="toggle" ? !quiet : value==="on") ? "OK" : "ERROR: preferences unavailable"
        }
        if (action==="lock") { close();lockRequested();return "OK: lock requested; check secure status" }
        if (action==="status") return JSON.stringify({locked:locked,secure:secure,page:page,preferences:Preferences.status,operation:Operations.message})
        if (action==="stop") { stopRequested();return "OK" }
        return "ERROR: invalid command"
    }
    Timer { interval:4000; running:root.initializing; onTriggered:root.initializing=false }
    Connections { target:Preferences; function onReadyChanged() { if (Preferences.ready && !Preferences.values.initialization.enabled) root.initializing=false } }
    IpcHandler { target:"magi"; function command(action:string, value:string):string { return root.command(action,value) } }
}
