pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ShortcutModel.js" as Model
Singleton {
    id: root
    property var conflicts: []
    property var entries: Model.build([],false).entries
    property bool available: false
    property string message: "Documented defaults; live bindings have not been read."
    function refresh() { if (!query.running) { query.running=true; deadline.restart() } }
    function unavailable(reason) { available=false; entries=Model.build([],false).entries; conflicts=[]; message=reason+" Showing documented defaults." }
    Process {
        id: query; command: ["hyprctl","binds","-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var rows=JSON.parse(text)
                    if (!Array.isArray(rows)) throw new Error("Invalid binding response")
                    var result=Model.build(rows,true)
                    root.entries=result.entries; root.conflicts=result.conflicts; root.available=true
                    root.message=result.conflicts.length ? "Conflicting bindings found; review your Hyprland configuration." : "Live Hyprland bindings. Actions without a binding are marked Unbound."
                } catch (error) { root.unavailable("Live shortcuts unavailable.") }
            }
        }
        onExited: (code,status) => { deadline.stop(); if (code!==0 || status!==0) root.unavailable("Hyprland query failed.") }
    }
    Timer { id: deadline; interval: 5000; onTriggered: { query.running=false; root.unavailable("Hyprland query timed out.") } }
}
