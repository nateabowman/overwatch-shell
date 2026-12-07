pragma Singleton
import QtQuick
import Quickshell
Singleton {
    property bool active: false
    onActiveChanged: if (active) Power.refresh()
    readonly property bool wifiOn: Network.wifiOn
    readonly property var networks: Network.networks
    readonly property bool btOn: BluetoothService.adapter ? BluetoothService.adapter.enabled : false
    readonly property var devices: BluetoothService.devices.map(d => ({mac:d.address,name:d.name,connected:d.connected,native:d}))
    readonly property string profile: Power.profile
    function setWifi(on) { Network.run({action:"radio",enabled:on}) }
    function setBt(on) { if (BluetoothService.adapter && BluetoothService.adapter.enabled !== on) BluetoothService.run("power") }
    function setProfile(profile) { Power.setProfile(profile) }
    function connect(ssid) { Shell.settingsPage = "Network"; Shell.toggle("settings") }
    function toggleDevice(device) { BluetoothService.run(device.connected ? "disconnect" : "connect",device.native) }
    function rescan() { Network.run({action:"scan"}) }
}
