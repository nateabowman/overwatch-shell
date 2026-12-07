pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property var brightnessDevices: []
    property var profiles: []
    property string profile: ""
    property string selectedDevice: ""
    onSelectedDeviceChanged: syncBrightness()
    function syncBrightness() { var selected=brightnessDevices.find(d => d.name===selectedDevice) || brightnessDevices[0]; if (selected) Shell.brightness=selected.value }
    Timer { interval: 10000; repeat: true; running: Shell.open==="control" || (Shell.open==="settings" && Shell.settingsPage==="Power and session"); onTriggered: root.refresh() }
    function refresh() { if (!query.running) query.running = true }
    function setProfile(value) { if (profiles.indexOf(value)>=0) Operations.run("Power profile",["powerprofilesctl","set",value]) }
    function brightness(value) {
        if (!brightnessDevices.length) { Operations.message = "No supported brightness device. Check brightnessctl and hardware."; return }
        var device = (brightnessDevices.find(d => d.name===selectedDevice) || brightnessDevices[0]).name
        Operations.run("Brightness",["brightnessctl","-d",device,"set",Math.round(Math.max(0.02,Math.min(1,value))*100)+"%"])
    }
    Connections { target: Operations; function onCompleted(label,success) { if (label === "Brightness" || label === "Power profile") root.refresh() } }
    Process {
        id: query
        command: ["python3",Qt.resolvedUrl("../scripts/power-read.py").toString().replace("file://","")]
        stdout: StdioCollector { onStreamFinished: { try { var result = JSON.parse(text); root.brightnessDevices = result.brightness; root.profiles = result.profiles; root.profile = result.profile; if (!result.brightness.some(d => d.name===root.selectedDevice)) root.selectedDevice=""; root.syncBrightness() } catch (error) {} } }
    }
    Component.onCompleted: refresh()
}
