pragma Singleton
import QtQuick
import Quickshell
Singleton {
    readonly property color base:"#0c0d0e"
    readonly property color panel:"#161718"
    readonly property color line:"#494137"
    readonly property color orange:"#f18b36"
    readonly property color text:"#f4eee3"
    readonly property color muted:"#b7afa1"
    readonly property color critical:"#ef5550"
    property real scale:1
    readonly property int body:Math.round(14*scale)
    readonly property int duration:0
    readonly property string heading:barlow.status===FontLoader.Ready ? barlow.name : "Sans Serif"
    readonly property string mono:plex.status===FontLoader.Ready ? plex.name : "Monospace"
    FontLoader { id:barlow;source:Qt.resolvedUrl("../fonts/BarlowCondensed-SemiBold.ttf") }
    FontLoader { id:plex;source:Qt.resolvedUrl("../fonts/IBMPlexMono-Regular.ttf") }
}
