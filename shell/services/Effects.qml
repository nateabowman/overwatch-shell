pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Requested preferences and effective capability share one policy for UI/playback.
Singleton {
    id: root
    readonly property bool onBattery: UPower.onBattery
    property bool staticAvailable: false
    property bool scanlinesAvailable: false
    readonly property var names: ({sounds:"Event sounds",voice:"Dispatch voice",decode:"Decode animation",scanlines:"Scanlines",static:"Static transitions",waveform:"Audio waveform",ambient:"Ambient audio"})
    function requested(key) {
        if (key === "sounds") return Preferences.sound.level > 0
        if (key === "voice") return Preferences.sound.level === 2 && Preferences.sound.voice
        return !!Preferences.effects[key]
    }
    function reason(key) {
        if (!requested(key)) return "Disabled"
        if (Preferences.appearance.stealth) return "Paused by Stealth"
        var audio = ["sounds","voice","ambient"].indexOf(key)>=0
        if (audio && Preferences.sound.volume<=0) return "Event volume is zero"
        if (key === "ambient" && Preferences.sound.level<2) return "Requires FX + voice sound mode"
        if (!audio && Preferences.motion.mode!=="full") return "Paused by motion preference"
        if (["scanlines","waveform","ambient"].indexOf(key)>=0 && onBattery) return "Paused on battery"
        if (audio) {
            if (Preferences.tools["pw-play"] === undefined || !Sounds.ready) return "Checking sound assets and player"
            if (!Preferences.tools["pw-play"]) return "pw-play unavailable"
            var prefix = key === "voice" ? "voice_" : key === "ambient" ? "amb_" : ""
            if (!Object.keys(Sounds.have).some(name => Sounds.have[name]>0 && (prefix ? name.startsWith(prefix) : !/^(voice_|amb_)/.test(name)))) return "Game sound assets unavailable"
        }
        if (key === "static" && !staticAvailable) return "Static artwork unavailable"
        if (key === "scanlines" && !scanlinesAvailable) return "Scanline shader unavailable"
        if (key === "waveform" && Preferences.tools.cava === undefined) return "Checking cava"
        if (key === "waveform" && !Preferences.tools.cava) return "cava unavailable"
        return ""
    }
    function enabled(key) { return reason(key)==="" }
    function setEnabled(key, value) {
        if (key === "sounds") Preferences.set("sound","level",value ? 1 : 0)
        else if (key === "voice") Preferences.set("sound","voice",value)
        else Preferences.set("effects",key,value)
    }
    readonly property var status: {
        // Explicit dependencies ensure changes within the policy refresh every consumer.
        var preferences=Preferences.values, tools=Preferences.tools, sounds=Sounds.have, ready=Sounds.ready
        var battery=onBattery, artwork=staticAvailable, shader=scanlinesAvailable
        return Object.keys(names).map(key => ({key:key,name:names[key],requested:requested(key),effective:enabled(key),reason:reason(key)}))
    }
    FileView { path: Assets.dir+"ui/static_0.png"; onLoaded: root.staticAvailable=true; onLoadFailed: root.staticAvailable=false }
    FileView { path: Qt.resolvedUrl("../overlay/scan.frag.qsb").toString().replace("file://",""); onLoaded: root.scanlinesAvailable=true; onLoadFailed: root.scanlinesAvailable=false }
}
