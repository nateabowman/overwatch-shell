pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One serialized writer. Presentation reads validated snapshots; writes are
// debounced, including writes made while a save is in flight.
Singleton {
    id: root
    property var values: ({
        version: 2,
        appearance: {stealth:false, wallpaper:0, backdropMode:"random", atmosphere:"Classic", density:"comfortable", textScale:1},
        motion: {mode:"full"}, sound: {level:2, volume:0.7, voice:true},
        effects: {decode:true, scanlines:true, static:true, waveform:true, ambient:true},
        panels: {taskbarPosition:"bottom", taskbarSize:40, autoHide:false, monitorPolicy:"all", groupApplications:false, pins:[]},
        launcher: {favorites:[], recents:[], fileSearch:false, folders:[]},
        notifications: {dnd:false, criticalBypass:true, historyLimit:100, scheduleEnabled:false, quietStart:"22:00", quietEnd:"07:00",appRules:{}},
        idle: {enabled:true, dimAfter:240, lockAfter:300, offAfter:360, sleepAfter:1200}, workspaces:{newWindowMode:"preserve"}, calendar:{zones:[]}, monitors: {}
    })
    readonly property var appearance: values.appearance
    readonly property var motion: values.motion
    readonly property var sound: values.sound
    readonly property var effects: values.effects
    readonly property var panels: values.panels
    readonly property var launcher: values.launcher
    readonly property var notifications: values.notifications
    readonly property var idle: values.idle
    readonly property var workspaces: values.workspaces
    readonly property var calendar: values.calendar
    readonly property var monitors: values.monitors
    property bool ready: false
    property bool pending: false
    property bool dirty: false
    property bool available: false
    property string status: "Loading preferences…"
    property string path: ""
    property var tools: ({})
    property var queue: []
    property var inFlight: null
    property string failure: ""
    signal completed(string action, bool success)

    function set(section, key, value) {
        if (!ready || !values[section] || values[section][key] === undefined) return false
        if (JSON.stringify(values[section][key]) === JSON.stringify(value)) return true
        var candidate = JSON.parse(JSON.stringify(values))
        candidate[section][key] = value
        // Check basic types/ranges locally so legacy property aliases remain safe.
        var old = values[section][key]
        if (typeof old !== typeof value) return false
        var enums = {newWindowMode:["preserve","floating","tiling"],backdropMode:["random","rotate","fixed"], atmosphere:["Classic","Minimal","Operational","Cinematic"], density:["compact","comfortable"], mode:["full","reduced","disabled"], taskbarPosition:["top","bottom"], monitorPolicy:["all","current","primary"]}
        if (enums[key] && enums[key].indexOf(value) < 0) return false
        var ranges = {wallpaper:[0,100000], textScale:[1,1.5], level:[0,2], volume:[0,1], taskbarSize:[32,72], historyLimit:[0,500], dimAfter:[30,86400], lockAfter:[30,86400], offAfter:[30,86400], sleepAfter:[30,86400]}
        if (ranges[key] && (!isFinite(value) || value < ranges[key][0] || value > ranges[key][1])) return false
        if (typeof value === "number" && key !== "volume" && key !== "textScale" && Math.floor(value) !== value) return false
        var i = candidate.idle
        if (!(i.dimAfter <= i.lockAfter && i.lockAfter <= i.offAfter && i.offAfter <= i.sleepAfter)) return false
        // Keep legacy level/voice setters consistent with the three sound modes.
        if (section === "sound" && key === "level") candidate.sound.voice = value === 2
        if (section === "sound" && key === "voice") candidate.sound.level = value ? 2 : Math.min(candidate.sound.level,1)
        values = candidate
        dirty = true
        saveTimer.restart()
        return true
    }
    function flush() {
        if (!dirty || !ready) return
        dirty = false
        request({action:"save", value:JSON.parse(JSON.stringify(values))})
    }
    function request(command) {
        queue = queue.concat([command])
        pump()
    }
    function pump() {
        if (!available || pending || !queue.length) return
        inFlight = queue[0]
        queue = queue.slice(1)
        pending = true
        worker.write(JSON.stringify(inFlight) + "\n")
    }
    function preset(name) {
        if (["Classic","Minimal","Operational","Cinematic"].indexOf(name)<0) return
        set("appearance","atmosphere",name)
        var immersive = name === "Classic" || name === "Cinematic"
        set("sound","level",name === "Minimal" ? 0 : immersive ? 2 : 1)
        for (var key of Object.keys(effects)) set("effects",key,immersive)
    }
    function cycleSounds() { set("sound","level",(sound.level+2)%3) }
    function reset(section) { flush(); request({action:"reset", section:section}) }
    function importFile(file) { flush(); request({action:"import", path:file}) }
    function exportFile(file) { flush(); request({action:"export", path:file}) }
    function diagnose() { request({action:"diagnostics"}) }
    function retry() { if (!worker.running) worker.running = true; else flush() }
    Timer { id: saveTimer; interval: 300; onTriggered: root.flush() }
    Process {
        id: worker
        command: ["python3", Qt.resolvedUrl("../scripts/preferences.py").toString().replace("file://", "")]
        stdinEnabled: true
        running: true
        onStarted: {
            root.available = true
            root.pending = false
            root.queue = [{action:"load"}].concat(root.queue)
            root.pump()
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    var response = JSON.parse(line)
                    var action = root.inFlight ? root.inFlight.action : ""
                    if (response.ok) {
                        // Never replace an edit made after a save was queued.
                        if (response.value && !root.dirty && !root.queue.some(c => c.action === "save")) root.values = response.value
                        if (response.tools) root.tools = response.tools
                        root.path = response.path || root.path
                        if (action === "save" || action === "import" || action === "reset") root.failure = ""
                        root.status = root.failure || response.message || (action === "load" ? "Loaded" : "Saved")
                        root.ready = true
                        if (action === "load") root.diagnose()
                    } else {
                        root.failure = response.message || "Operation failed"
                        root.status = root.failure
                        // Reload the validated store after a rejected candidate.
                        if (action === "save" && response.kind === "io") root.dirty = true
                        else if (action === "save" && !root.dirty) root.queue = [{action:"load"}].concat(root.queue)
                    }
                    root.pending = false
                    root.completed(action, !!response.ok)
                    root.inFlight = null
                    root.pump()
                } catch (error) { root.failure="Invalid preference worker response"; root.status=root.failure; root.available=false; worker.running=false }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.length) root.status = text.trim() }
        onExited: (code, exitStatus) => {
            root.available = false
            if (root.inFlight) root.queue = [root.inFlight].concat(root.queue)
            root.inFlight = null
            root.pending = false
            root.status = "Preference worker stopped (" + code + "). Retry from diagnostics."
        }
    }
}
