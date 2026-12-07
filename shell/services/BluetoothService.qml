pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []
    property bool ownedDiscovery: false
    function endDiscovery() { if (ownedDiscovery && adapter) adapter.discovering=false; ownedDiscovery=false }
    property string state: "idle"
    property string message: ""
    property string action: ""
    property string address: ""
    property bool desired: false
    property double deadline: 0
    readonly property bool pending: state === "pending"
    function run(operation,device) {
        if (pending) return
        if (!adapter) { state = "failure"; message = "No Bluetooth adapter. Check BlueZ and hardware."; return }
        action = operation; address = device ? device.address : ""; state = "pending"; deadline = Date.now()+20000
        message = operation === "pair" ? "Pairing. PIN or confirmation requests require a system Bluetooth agent." : "Working…"
        if (operation === "power") { desired = !adapter.enabled; adapter.enabled = desired }
        else if (operation === "discover") { desired = !adapter.discovering; adapter.discovering = desired; ownedDiscovery=desired }
        else if (device && operation === "pair") device.pair()
        else if (device && operation === "connect") device.connect()
        else if (device && operation === "disconnect") device.disconnect()
        else if (device && operation === "forget") device.forget()
        else { state = "failure"; message = "Device no longer exists" }
    }
    function cancel() { var device = devices.find(d => d.address===address); if (device && device.pairing) device.cancelPair(); state = "cancelled"; message = "Cancelled" }
    function retry() { run(action,devices.find(d => d.address===address)) }
    Timer {
        interval: 200; repeat: true; running: root.pending
        onTriggered: {
            var device = root.devices.find(d => d.address===root.address)
            var success = root.adapter && ((root.action === "power" && root.adapter.enabled === root.desired) || (root.action === "discover" && root.adapter.discovering === root.desired))
            if (root.action === "forget") success = !device
            if (device) success = success || (root.action === "pair" && device.paired) || (root.action === "connect" && device.connected) || (root.action === "disconnect" && !device.connected)
            if (success) { root.state = "success"; root.message = "Completed" }
            else if (Date.now() >= root.deadline || !root.adapter) { root.state = "failure"; root.message = "Bluetooth operation timed out or adapter disappeared. Retry or use the native Bluetooth manager." }
        }
    }
}
