import QtQuick
import qs.core
import qs.services
Column {
    id: root
    width: parent.width; spacing: 10
    property bool previewing: false
    StatusView { width: parent.width; message: Theme.t("SIGNAL CONTROL · Effects status","Effects status"); detail: "Enabled is your saved choice. Active means the effect is available; continuous effects pause on battery. Previews respect Stealth and motion preferences." }
    Repeater {
        model: Effects.status
        Column {
            required property var modelData
            width: root.width; spacing: 4
            Button {
                objectName: "setting-"+modelData.key
                width: parent.width; text: modelData.name+" · "+(modelData.requested ? "Enabled" : "Disabled")
                checked: modelData.requested
                onClicked: Effects.setEnabled(modelData.key,!modelData.requested)
            }
            Text { width: parent.width; text: modelData.effective ? "Active when triggered" : modelData.reason; wrapMode: Text.Wrap; color: modelData.effective ? Theme.teal : Theme.muted; font.family: Theme.mono; font.pixelSize: Theme.secondarySize; textFormat: Text.PlainText }
        }
    }
    Flow {
        width: parent.width; spacing: 8
        Button { text: "Preview effects"; enabled: !root.previewing && (Effects.enabled("decode") || Effects.enabled("static") || Effects.enabled("scanlines") || Effects.enabled("waveform")); onClicked: { root.previewing=true; previewText.restart(); burst.fire(); previewEnd.restart() } }
        Button { text: "Preview sound"; enabled: Effects.enabled("sounds"); onClicked: { var name=Object.keys(Sounds.have).find(n => Sounds.have[n]>0 && !/^(voice_|amb_)/.test(n)); if (name) Sounds.play(name,0.36) } }
        Button { text: "Preview voice"; enabled: Effects.enabled("voice"); onClicked: { var name=Object.keys(Sounds.have).find(n => n.startsWith("voice_")); if (name) Sounds.play(name,0.4) } }
    }
    Item {
        width: parent.width; height: root.previewing ? 82 : 0; visible: root.previewing; clip: true
        Chamfer { anchors.fill: parent; fillColor: Theme.panelSolid }
        DecodeText { decorative: true; id: previewText; anchors.centerIn: parent; target: "CIVIL PROTECTION // SIGNAL ACQUIRED"; font.pixelSize: Theme.secondarySize }
        StaticBurst { id: burst; anchors.fill: parent }
        ShaderEffect { anchors.fill: parent; visible: root.previewing && Effects.enabled("scanlines"); property real time: 0; property real lines: height/2; fragmentShader: Qt.resolvedUrl("../overlay/scan.frag.qsb"); Timer { interval: 110; repeat: true; running: parent.visible; onTriggered: parent.time+=0.11 } }
        Text { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } text: Effects.enabled("waveform") ? "Waveform responds to playing audio in the top bar" : ""; color: Theme.muted; font.pixelSize: 10 }
    }
    Timer { id: previewEnd; interval: 2000; onTriggered: root.previewing=false }
    onVisibleChanged: if (!visible) { root.previewing=false; previewEnd.stop() }
}
