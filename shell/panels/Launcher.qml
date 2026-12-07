import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services

// Left-hand terminal panel. Two modes: application index and clipboard records.
PanelWindow {
    id: win
    readonly property bool emoji: Shell.open === "emoji"
    readonly property bool clip: Shell.open === "clipboard" || emoji     // list mode without icons
    readonly property bool shown: Shell.open === "launcher" || clip
    property var results: []

    visible: lifecycle.retained
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    PanelLifecycle { id: lifecycle; requested: win.shown && !Shell.locked }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "overwatch-panel"
    WlrLayershell.keyboardFocus: lifecycle.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property var contextItem: null
    property string commandReview: ""
    property bool clearReview: false
    property bool awaitingCopy: false
    function refresh() {
        var q = input.text.trim().toLowerCase()
        if (emoji) results = Emoji.search(q).map(item => ({name:item.emoji + "   " + item.name,id:item.emoji,sub:"",group:"Emoji"}))
        else if (clip) results = Clipboard.entries.filter(item => !q || item.name.toLowerCase().indexOf(q)>=0)
        else { Search.setQuery(input.text); results = Search.results }
        list.currentIndex = 0
    }
    function activate(item) {
        if (!item) return
        if (emoji) { awaitingCopy = true; Clipboard.writeText(item.id) }
        else if (clip) { awaitingCopy = true; Clipboard.request("copy",item.id) }
        else if (item.command) commandReview = item.command
        else if (item.setting) Shell.openSetting(item.setting,win.screen)
        else if (item.panel) Shell.toggle(item.panel,win.screen)
        else if (item.copy) { awaitingCopy = true; Clipboard.writeText(item.copy) }
        else if (item.path) { Quickshell.execDetached(["xdg-open",item.path]); Shell.close() }
        else if (item.entry) { item.entry.execute(); Search.launched(item.id); Shell.close() }
        Shell.fx("select")
    }
    onShownChanged: {
        awaitingCopy = false
        if (!shown) return
        input.text = ""; contextItem = null; commandReview = ""; clearReview = false
        if (clip && !emoji) Clipboard.refresh()
        refresh(); burst.fire(); input.forceActiveFocus()
    }
    Connections { target: Search; function onResultsChanged() { if (win.shown && !win.clip) win.results = Search.results } }
    Connections { target: Clipboard; function onEntriesChanged() { if (win.shown && win.clip && !win.emoji) win.refresh() } function onCopied() { if (win.shown && win.awaitingCopy) { win.awaitingCopy = false; Shell.close() } } }
    Connections { target: Emoji; function onEntriesChanged() { if (win.shown && win.emoji) win.refresh() } }

    Rectangle {
        anchors.fill: parent
        enabled: lifecycle.interactive
        opacity: lifecycle.progress
        color: Qt.rgba(0.02, 0.03, 0.04, 0.28)
        TapHandler { onTapped: point => { var p = point.position; if (p.x < panel.x || p.x > panel.x + panel.width || p.y < panel.y || p.y > panel.y + panel.height) Shell.close() } }
    }

    Item {
        id: panel
        Keys.onEscapePressed: Shell.close()
        width: Math.min(440 * Theme.textScale, Math.max(240, win.width - 20))
        anchors { top: parent.top; bottom: parent.bottom; topMargin: 10; bottomMargin: 10 }
        x: 10
        enabled: lifecycle.interactive
        opacity: lifecycle.progress
        transform: Translate { x: Theme.fullMotion ? -1 * (panel.width + 20) * (1 - lifecycle.progress) : 0 }


        Chamfer { anchors.fill: parent; cut: 14; tl: false; bl: false; fillColor: Theme.panelSolid }
        Backdrop { role: "panel_launcher"; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1; rightMargin: 15 } height: 190 }
        StaticBurst { id: burst; anchors.fill: parent; anchors.margins: 1; anchors.rightMargin: 15 }
        TapHandler { }  // swallow clicks so the backdrop does not close the panel

        // side rule with tick marks
        Column {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 9
            Repeater { model: Theme.stealth ? 0 : 14; Rectangle { width: index % 4 === 0 ? 8 : 4; height: 1; color: Theme.tealDim; anchors.right: parent.right } }
        }

        Column {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            spacing: 10

            Row {
                spacing: 10
                Emblem { implicitWidth: 22; implicitHeight: 22; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    spacing: 1
                    Text {
                        text: win.emoji ? Theme.t("GLYPH INDEX · Emoji","Emoji") : win.clip ? Theme.t("RECORDS · Clipboard","Clipboard") : Theme.t("APPLICATION INDEX","Applications")
                        color: Theme.white
                        font.family: Theme.label; font.pixelSize: Math.round(16 * Theme.textScale); font.weight: Font.Bold; font.letterSpacing: 2
                    }
                    DecodeText { decorative: true;
                        target: Theme.stealth ? "Type to search" : (win.emoji ? "GLYPH INDEX // SUPER+PERIOD" : win.clip ? "CLIPBOARD RECORDS // SUPER+V" : "APPLICATION INDEX // SUPER+SPACE")
                        color: Theme.muted
                        font.pixelSize: Math.round(10 * Theme.textScale)
                    }
                }
            }
            Text {
                visible: Theme.glyphs !== ""
                text: "civil protection index"
                color: Theme.teal
                opacity: 0.55
                font.family: Theme.glyphs; font.pixelSize: Math.round(11 * Theme.textScale); font.letterSpacing: 1
            }

            Item {
                width: parent.width; height: Theme.controlHeight
                Chamfer { anchors.fill: parent; cut: 6; tr: false; bl: false; fillColor: Theme.fill; strokeColor: Theme.teal }
                Label { id: qlabel; text: Theme.t("QUERY", "Search"); color: Theme.teal; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } }
                TextInput {
                    id: input
                    anchors { left: qlabel.right; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    color: Theme.white
                    selectionColor: Theme.teal
                    selectedTextColor: Theme.base
                    font.family: Theme.mono; font.pixelSize: Math.round(15 * Theme.textScale)
                    clip: true
                    cursorDelegate: Rectangle { width: 8; color: Theme.teal; opacity: 0.8 }
                    onTextChanged: win.refresh()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) { Shell.close(); event.accepted = true }
                        else if (event.key === Qt.Key_Down) { list.incrementCurrentIndex(); event.accepted = true }
                        else if (event.key === Qt.Key_Up) { list.decrementCurrentIndex(); event.accepted = true }
                        else if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) { win.contextItem = win.results[list.currentIndex]; event.accepted = true }
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.activate(win.results[list.currentIndex]); event.accepted = true }
                    }
                }
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: management.visible ? management.top : power.top; leftMargin: 20; rightMargin: 20; topMargin: 12; bottomMargin: 10 }
            clip: true
            model: win.results
            spacing: 2
            highlightMoveDuration: 0
            onCurrentIndexChanged: {
                if (win.shown) Shell.fx("move")
                if (win.clip && !win.emoji && win.results[currentIndex]) Clipboard.inspect(win.results[currentIndex].id)
            }
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem
                width: list.width
                height: Math.round((win.clip ? 36 : 44) * Theme.textScale)

                Rectangle { anchors.fill: parent; color: row.current ? Theme.fill : "transparent" }
                Rectangle { width: 2; height: parent.height; color: row.current ? Theme.teal : "transparent" }

                Text {
                    id: num
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: ("00" + (row.index + 1)).slice(-3)
                    color: row.current ? Theme.teal : Theme.faint
                    font.family: Theme.mono; font.pixelSize: Math.round(11 * Theme.textScale)
                }
                AppIcon {
                    id: icon
                    name: row.modelData.name
                    visible: !win.clip
                    anchors { left: num.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    implicitSize: win.clip ? 0 : 24
                    source: win.clip || !row.modelData.icon ? "" : Quickshell.iconPath(row.modelData.icon, true)
                }
                Column {
                    anchors { left: icon.right; leftMargin: win.clip ? 0 : 10; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: -1
                    Text {
                        width: parent.width
                        text: row.modelData.name
                        color: row.current ? Theme.white : Theme.text
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: win.emoji ? Theme.plainFont : win.clip ? Theme.mono : Theme.label
                        font.pixelSize: Math.round((win.emoji ? 15 : win.clip ? 12 : 15) * Theme.textScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: win.clip ? 0 : 0.6
                    }
                    Text {
                        width: parent.width
                        visible: !win.clip && text.length > 0
                        text: (row.modelData.group || "") + (row.modelData.sub ? " · " + row.modelData.sub : "")
                        color: Theme.muted
                        elide: Text.ElideRight
                        font.family: Theme.mono; font.pixelSize: Math.round(10 * Theme.textScale)
                    }
                }
                HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = row.index }
                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onTapped: (point, button) => { if (button === Qt.RightButton) win.contextItem = row.modelData; else win.activate(row.modelData) }
                }
            }
        }

        // Power controls: each opens the session panel on that action (countdown for the destructive ones)
        Column {
            id: management
            anchors { left: parent.left; right: parent.right; bottom: power.top; margins: 20; bottomMargin: 8 }
            spacing: 6
            visible: win.clip || win.awaitingCopy || win.contextItem !== null || win.commandReview.length > 0 || (!win.results.length)
            StatusView { width: parent.width; visible: win.awaitingCopy; message: Clipboard.message; detail: Clipboard.pending ? "Copying to the clipboard" : "Select the result again to retry copying." }
            Button { text: "Restart clipboard service"; visible: win.awaitingCopy && !Clipboard.available; onClicked: Clipboard.retry() }
            StatusView { width: parent.width; visible: !win.results.length; message: "No results"; detail: win.emoji ? Emoji.error : win.clip ? Clipboard.message : Search.error || "Try a different query. Use = for arithmetic or > to review a command." }
            StatusView { width: parent.width; visible: win.clip && !win.emoji; message: Clipboard.message; detail: "Pinned items persist privately after restart. Ordinary history is managed by cliphist." }
            Text { width: parent.width; visible: win.clip && !win.emoji && Clipboard.preview.text.length > 0; text: Clipboard.preview.text; textFormat: Text.PlainText; color: Theme.textSecondary; font.family: Theme.plainFont; font.pixelSize: Theme.secondarySize; maximumLineCount: 3; wrapMode: Text.Wrap; elide: Text.ElideRight }
            Image { width: parent.width; height: 100; visible: win.clip && !win.emoji && Clipboard.preview.image.length > 0; source: Clipboard.preview.image ? "file://" + Clipboard.preview.image : ""; fillMode: Image.PreserveAspectFit }
            Flow {
                width: parent.width; spacing: 6; visible: win.clip && !win.emoji
                Button { text: "Pin"; enabled: !!win.results[list.currentIndex]; onClicked: Clipboard.request("pin",win.results[list.currentIndex].id) }
                Button { text: "Delete"; enabled: !!win.results[list.currentIndex]; onClicked: Clipboard.request("delete",win.results[list.currentIndex].id) }
                Button { text: "Clear history"; onClicked: win.clearReview = true }
                Button { text: "Retry"; onClicked: Clipboard.retry() }
                Button { text: "Confirm clear"; visible: win.clearReview; destructive: true; onClicked: { Clipboard.request("clear","",true); win.clearReview = false } }
                Button { text: "Cancel"; visible: win.clearReview; onClicked: win.clearReview = false }
            }
            Flow {
                width: parent.width; spacing: 6; visible: !!win.contextItem && !win.clip
                Button { text: win.contextItem && win.contextItem.favorite ? "Unfavorite" : "Favorite"; enabled: !!win.contextItem && !!win.contextItem.entry; onClicked: Search.favorite(win.contextItem.id) }
                Repeater {
                    model: win.contextItem && win.contextItem.entry ? win.contextItem.entry.actions : []
                    Button { required property var modelData; text: modelData.name; onClicked: { modelData.execute(); Search.launched(win.contextItem.id); Shell.close() } }
                }
                Button { text: "Close menu"; onClicked: win.contextItem = null }
            }
            StatusView { width: parent.width; visible: win.commandReview.length > 0; message: "Run this command in a shell?"; detail: win.commandReview }
            Flow {
                width: parent.width; spacing: 8; visible: win.commandReview.length > 0
                Button { text: "Execute command"; destructive: true; onClicked: { Shell.run(win.commandReview); Shell.close() } }
                Button { text: "Cancel"; onClicked: win.commandReview = "" }
            }
        }
        Row {
            id: power
            anchors { left: parent.left; right: parent.right; bottom: foot.top; leftMargin: 20; rightMargin: 20; bottomMargin: 10 }
            spacing: 6
            Repeater {
                model: [ { a: "SEAL", b: "Lock", i: 0 }, { a: "STASIS", b: "Sleep", i: 2 }, { a: "RELOCATE", b: "Log out", i: 1 },
                         { a: "RECYCLE", b: "Restart", i: 3 }, { a: "AMPUTATE", b: "Shut down", i: 4 } ]
                delegate: Button {
                    required property var modelData
                    width: (power.width - 4 * power.spacing) / 5
                    text: Theme.t(modelData.a,modelData.b)
                    Accessible.name: modelData.b
                    destructive: modelData.i === 4
                    onClicked: Shell.sessionRequested(modelData.i)
                }
            }
        }
        Row {
            id: foot
            anchors { left: parent.left; bottom: parent.bottom; margins: 20 }
            spacing: 14
            Label { text: win.results.length + Theme.t(" RECORDS", " results") }
            Label { text: Theme.t("ENTER  EXECUTE", "Enter to open"); color: Theme.faint }
            Label { text: Theme.t("ESC  DISMISS", "Esc to close"); color: Theme.faint }
        }
    }
}
