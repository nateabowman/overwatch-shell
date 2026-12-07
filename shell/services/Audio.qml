pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    readonly property bool ready: Pipewire.ready
    // Repeater models contain stable names, never transient PwNode QObjects.
    // Quickshell 0.3.1 can destroy a node while Qt is regenerating a Repeater
    // model after PipeWire hot-plug events.
    readonly property var itemNames: Pipewire.nodes.values.filter(n => n.type & PwNodeType.Audio).map(n => n.name).sort()
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.type & PwNodeType.Audio) }
    function device(name) { return Pipewire.nodes.values.find(n => n.name === name) || null }
    function select(node) {
        if (!node || Pipewire.nodes.values.indexOf(node)<0) return
        if (node.isSink) Pipewire.preferredDefaultAudioSink = node
        else Pipewire.preferredDefaultAudioSource = node
    }
    function volume(node,value) { if (node && Pipewire.nodes.values.indexOf(node)>=0 && node.audio) { node.audio.muted = false; node.audio.volume = Math.max(0,Math.min(1,value)) } }
    function mute(node) { if (node && Pipewire.nodes.values.indexOf(node)>=0 && node.audio) node.audio.muted = !node.audio.muted }
}
