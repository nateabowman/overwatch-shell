import QtQuick
import qs.core
import qs.services

// City 17 radio controls, shown inside the control panel.
Column {
    spacing: 6
    visible: Radio.tracks.length > 0 && !Theme.stealth
    StatusView { width: parent.width; message: Radio.error; visible: Radio.error.length>0 }
    Slider { width: parent.width; accessibleName: "Radio volume"; value: Radio.volume/100; onMoved: value => Radio.volume=Math.round(value*100) }
    Label { text: "CITY 17 BROADCAST  //  " + Radio.tracks.length + " RECORDINGS" }
    Item {
        width: parent.width; height: 44
        Chamfer { anchors.fill: parent; cut: 7; tr: false; bl: false; fillColor: Radio.playing ? Theme.fill : "transparent"; strokeColor: Radio.playing ? Theme.teal : Theme.faint }
        DecodeText {
            anchors { left: parent.left; leftMargin: 12; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            target: Radio.playing ? Radio.title.toUpperCase() : "TRANSMITTER IDLE"
            color: Radio.playing ? Theme.white : Theme.muted
            elide: Text.ElideRight
            font.pixelSize: Math.round(12 * Theme.textScale)
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 6
            Repeater {
                model: [ { t: Radio.playing ? "HALT" : "TRANSMIT", f: () => Radio.toggle() }, { t: "NEXT", f: () => Radio.next() } ]
                delegate: Button {
                    required property var modelData
                    text: modelData.t
                    onClicked: modelData.f()
                }
            }
        }
    }
}
