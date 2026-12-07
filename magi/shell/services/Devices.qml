pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
Singleton {
    readonly property var sink: Magi.fixture ? null : Pipewire.defaultAudioSink
    readonly property var source: Magi.fixture ? null : Pipewire.defaultAudioSource
    readonly property bool audioReady: !Magi.fixture && Pipewire.ready
    readonly property var outputs: Magi.fixture ? [] : Pipewire.nodes.values.filter(n=>n.isSink && !n.isStream)
    readonly property var inputs: Magi.fixture ? [] : Pipewire.nodes.values.filter(n=>!n.isSink && !n.isStream)
    readonly property var players: Magi.fixture ? [] : Mpris.players.values
    readonly property var battery: Magi.fixture ? null : UPower.displayDevice
    readonly property var tray: Magi.fixture ? [] : SystemTray.items.values
    PwObjectTracker { objects: Magi.fixture ? [] : [Pipewire.defaultAudioSink,Pipewire.defaultAudioSource].filter(n=>n) }
    function mute(node) { if (!Magi.fixture && node && node.audio) node.audio.muted=!node.audio.muted }
    function volume(node,delta) { if (!Magi.fixture && node && node.audio) node.audio.volume=Math.max(0,Math.min(1,node.audio.volume+delta)) }
    function select(node) { if (Magi.fixture || !node) return; if (node.isSink) Pipewire.preferredDefaultAudioSink=node;else Pipewire.preferredDefaultAudioSource=node }
    function action(name,args) { Operations.run(name,["python3",Windows.tool].concat(args)) }
}
