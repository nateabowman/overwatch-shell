pragma Singleton
import QtQuick
import Quickshell
import qs.services
Singleton {
    readonly property color base:"#0c0d0e"
    readonly property color panel:"#161718"
    readonly property color line:"#494137"
    readonly property color orange:"#f18b36"
    readonly property color text:"#f4eee3"
    readonly property color muted:"#b7afa1"
    readonly property color critical:"#ef5550"
    readonly property real scale:Preferences.values.appearance.textScale
    readonly property int body:Math.round(14*scale)
    readonly property int duration:Preferences.values.motion.mode==="disabled" || Magi.quiet ? 0 : Preferences.values.motion.mode==="reduced" ? 90 : 180
    readonly property string heading:barlow.status===FontLoader.Ready ? barlow.name : "Sans Serif"
    readonly property string mono:plex.status===FontLoader.Ready ? plex.name : "Monospace"
    FontLoader { id:barlow;source:Qt.resolvedUrl("../assets/fonts/BarlowCondensed-SemiBold.ttf") }
    FontLoader { id:plex;source:Qt.resolvedUrl("../assets/fonts/IBMPlexMono-Regular.ttf") }
}
