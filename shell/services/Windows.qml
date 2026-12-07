pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import "WindowModel.js" as WindowModel

// Every open window, for the taskbar and the window controls in the top bar.
Singleton {
    id: root
    property var list: []        // { address, cls, title, ws, minimized, focus, active }
    property var active: null
    // The same windows for views: addresses in the order the windows first appeared (it never
    // reshuffles, unlike Hyprland's own list, which is in stacking order) and a lookup by address.
    // All of these are only reassigned when something changed, so views are not rebuilt per poll.
    property var order: []
    property var byAddress: ({})
    readonly property var blank: ({ address: "", cls: "", title: "", ws: "", minimized: false, focus: -1, active: false })
    property var attention: []
    property string sig: ""
    // Title bars from the hyprbars plugin: height (0 = plugin not loaded) and the
    // classes that get none. Written by ~/.config/hypr/config/titlebars.lua.
    property int barHeight: 0
    property var nobar: /^$/
    function barFor(cls) { return barHeight > 0 && cls && !nobar.test(cls) ? barHeight : 0 }
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/overwatch/titlebars"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.barHeight = parseInt(text()) || 0
        onLoadFailed: root.barHeight = 0
    }
    FileView {
        path: Qt.resolvedUrl("../nobar.txt").toString().replace("file://", "")
        onLoaded: root.nobar = new RegExp(text().trim())
    }
    // Addresses left out of the taskbar and switcher (one per line). demo/owdemo writes this
    // while it records, so windows that were already open stay out of the picture.
    property string hidden: ""
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/overwatch-hidden"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { root.hidden = text(); root.poll() }
        onLoadFailed: { root.hidden = ""; root.poll() }
    }
    readonly property string tool: Qt.resolvedUrl("../scripts/owwin").toString().replace("file://", "")

    function act(cmd, address) {
        if (["minimize", "restore", "toggle", "focus", "maximize", "close", "float-all"].indexOf(cmd) < 0) return
        if (address && !/^0x[0-9a-fA-F]{1,16}$/.test(address)) return
        var args = [tool, cmd]
        if (address) args.push(address)
        Operations.run("Window " + cmd, args)
    }
    function dispatch(lua) { Operations.run("Workspace",["hyprctl", "dispatch", lua]) }
    function snap(address, layout) {
        if (!/^0x[0-9a-fA-F]{1,16}$/.test(address) || ["left","right","tl","tr","bl","br","center"].indexOf(layout)<0) return
        Operations.run("Window snap",[tool,"snap",layout,address])
    }
    function move(address,workspace) {
        if (!/^0x[0-9a-fA-F]{1,16}$/.test(address) || workspace<1 || workspace>999 || Math.floor(workspace)!==workspace) return
        Operations.run("Window move",[tool,"workspace",address,String(workspace)])
    }
    Connections { target: Operations; function onCompleted(label,success) { if (label.startsWith("Window")) root.poll() } }

    Process {
        id: query
        command: ["hyprctl", "clients", "-j"]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => query.buf += data }
        onRunningChanged: {
            if (running) { buf = ""; return }
            try {
                var next = WindowModel.snapshot(JSON.parse(buf), root.order, root.hidden, root.attention)
                if (next.signature === root.sig) return
                root.sig = next.signature
                root.byAddress = next.byAddress
                if (next.order.join() !== root.order.join()) root.order = next.order
                root.list = next.list
                root.active = next.active
                root.attention = root.attention.filter(address => next.byAddress[address] && !next.byAddress[address].active)
            } catch (e) { }
        }
    }
    function poll() { if (!query.running) query.running = true; else again.start() }
    Timer { id: again; interval: 120; onTriggered: root.poll() }
    Timer { id: soon; interval: 60; onTriggered: root.poll() }
    Timer { id: titles; interval: 700; onTriggered: root.poll() }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            var n = event.name
            if (n === "urgent") { var address = "0x" + event.data.replace(/^0x/, ""); if (root.attention.indexOf(address)<0) root.attention = root.attention.concat([address]); soon.restart() }
            if (n === "windowtitlev2") { if (!titles.running) titles.start(); return }
            if (n === "minimized") {
                var p = event.data.split(",")
                if (p[1] === "1") root.act("minimize", "0x" + p[0])
            }
            if (n === "activewindowv2" || n === "openwindow" || n === "closewindow" || n === "movewindowv2"
                || n === "fullscreen" || n === "workspacev2" || n === "minimized") soon.restart()
        }
    }
    Component.onCompleted: poll()
}
