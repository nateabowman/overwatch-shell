import QtQuick
import Quickshell.Services.Mpris
import qs.core
Column {
    id: root
    width: parent.width; spacing: 12
    Repeater {
        model: Mpris.players.values
        Column {
            required property var modelData
            width: root.width; spacing: 8
            Image { width: parent.width; height: 100; source: modelData.trackArtUrl; fillMode: Image.PreserveAspectFit; visible: status===Image.Ready }
            StatusView { width: parent.width; message: modelData.trackTitle || modelData.identity; detail: modelData.trackArtist }
            Flow { width: parent.width; spacing: 8
                Button { text: "Previous"; enabled: modelData.canGoPrevious; onClicked: modelData.previous() }
                Button { text: modelData.isPlaying ? "Pause" : "Play"; enabled: modelData.canTogglePlaying; onClicked: modelData.togglePlaying() }
                Button { text: "Next"; enabled: modelData.canGoNext; onClicked: modelData.next() }
            }
            Slider { width: parent.width; accessibleName: "Playback position"; visible: modelData.positionSupported && modelData.lengthSupported && modelData.length>0; enabled: modelData.canSeek; value: modelData.length>0 ? modelData.position/modelData.length : 0; onMoved: value => modelData.position=value*modelData.length }
        }
    }
}
