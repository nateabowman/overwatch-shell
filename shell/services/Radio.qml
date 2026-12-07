pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// "City 17 radio": shuffles the Half-Life soundtrack copied to ~/Music/Half-Life 2.
// Plays through ffplay; nothing is registered with the system. Stops in stealth.
Singleton {
    id: root
    property var tracks: []
    property int index: -1
    property bool playing: false
    property bool advancing: false
    property string error: ""
    property int failures: 0
    property int volume: 55
    property real seekPosition: 0
    property real playbackAt: 0
    onVolumeChanged: if (playing) volumeChange.restart()
    Timer { id: volumeChange; interval: 300; onTriggered: if (root.playing && player.running) { root.seekPosition+=Math.max(0,(root.playbackAt>0 ? (Date.now()-root.playbackAt)/1000 : 0)); root.advancing=true; player.running=false; restart.restart() } }
    Timer { interval: 500; repeat: true; running: root.playing; onTriggered: if (!player.running && !restart.running) { root.error="Player could not start. Check ffplay."; root.stop() } }
    readonly property string title: index >= 0 && index < tracks.length
        ? tracks[index].replace(/^.*\//, "").replace(/\.(mp3|wav)$/, "").replace(/_/g, " ") : ""

    function toggle() { playing ? stop() : play() }
    function play() { if (!tracks.length) { error="No soundtrack files found"; return }; error=""; failures=0; advancing=false; if (index < 0) pick(); playing = true; player.running = true }
    function stop() { volumeChange.stop(); restart.stop(); playing = false; player.running = false; seekPosition=0 }
    function next() { advancing=true; pick(); if (playing) { player.running=false; restart.start() } }
    function pick() {
        seekPosition=0
        if (tracks.length < 2) { index = tracks.length - 1; return }
        var i = index
        while (i === index) i = Math.floor(Math.random() * tracks.length)
        index = i
    }
    Timer { id: restart; interval: 150; onTriggered: if (root.playing) player.running = true }

    Process {
        id: finder
        running: true
        command: ["sh", "-c", "find \"$HOME/Music/Half-Life 2\" -type f \\( -name '*.mp3' -o -name '*.wav' \\) 2>/dev/null | sort"]
        property var found: []
        stdout: SplitParser { onRead: line => finder.found.push(line) }
        onRunningChanged: if (!running) root.tracks = found
    }
    Process {
        id: player
        command: ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", "-volume", String(root.volume), "-ss", root.seekPosition.toFixed(2), root.index >= 0 ? root.tracks[root.index] : ""]
        onStarted: root.playbackAt=Date.now()
        onExited: (code,status) => {
            if (!root.playing) return
            if (root.advancing) { root.advancing=false; return }
            if (code!==0) {
                root.failures++
                if (root.failures>=3) { root.error="Playback failed. Check ffplay and the soundtrack files."; root.stop(); return }
            } else root.failures=0
            root.pick(); restart.start()
        }
    }
    Connections { target: Assets; function onStealthChanged() { if (Assets.stealth) root.stop() } }
}
