import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

PanelWindow {
    id: win
    readonly property bool shown: Shell.open === "diagnostics"
    readonly property string toolsSummary: Object.keys(Preferences.tools).sort().map(name => name + (Preferences.tools[name] ? " — available" : " — missing")).join("\n")
    property string originMonitor: ""
    screen: Shell.screenNamed(originMonitor)
    Connections { target: Shell; function onOpenChanged() { if (win.shown) win.originMonitor = Shell.panelMonitor } }
    visible: life.retained
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "overwatch-diagnostics"
    WlrLayershell.keyboardFocus: life.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelLifecycle { id: life; requested: win.shown && !Shell.locked }
    onShownChanged: if (shown) { Preferences.diagnose(); surface.forceActiveFocus() }
    Rectangle {
        anchors.fill: parent
        color: "#66000000"
        opacity: life.progress
        enabled: life.interactive
        TapHandler { onTapped: Shell.close() }
    }
    Chamfer {
        id: surface
        anchors.centerIn: parent
        width: Math.min(680 * Theme.textScale, win.width - 24)
        height: Math.min(740 * Theme.textScale, win.height - 24)
        fillColor: Theme.surface
        strokeColor: Theme.line
        opacity: life.progress
        enabled: life.interactive
        focus: true
        Keys.onEscapePressed: Shell.close()
        TapHandler {}
        Flickable {
            layer.enabled: true
            anchors.fill: parent; anchors.margins: 20
            contentHeight: contents.implicitHeight
            clip: true
            Column {
                id: contents
                width: parent.width
                spacing: 12
                Row {
                    width: parent.width
                    Text { width: parent.width - closeButton.width; text: "Diagnostics and preferences"; color: Theme.textPrimary; font.family: Theme.label; font.pixelSize: Theme.bodySize + 4 }
                    Button { id: closeButton; text: "Close"; onClicked: Shell.close() }
                }
                StatusView {
                    width: parent.width
                    message: Preferences.pending ? "Working…" : Preferences.status
                    detail: Preferences.path
                    failure: Preferences.failure.length > 0 || !Preferences.available
                }
                Flow {
                    width: parent.width
                    spacing: 8
                    Button { text: "Refresh tools"; onClicked: Preferences.diagnose() }
                    Button { text: "Retry save"; onClicked: Preferences.retry() }
                }
                Text { text: "Appearance"; color: Theme.textPrimary; font.pixelSize: Theme.bodySize; font.family: Theme.label }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: ["Classic", "Minimal", "Operational", "Cinematic"]
                        Button {
                            required property string modelData
                            text: modelData
                            checked: Preferences.appearance.atmosphere === modelData
                            onClicked: Preferences.preset(modelData)
                        }
                    }
                }
                Button { text: Assets.stealth ? "Stealth: on" : "Stealth: off"; checked: Assets.stealth; onClicked: Assets.stealth = !Assets.stealth }
                Flow {
                    width: parent.width
                    spacing: 8
                    Button { text: "Compact"; checked: Preferences.appearance.density === "compact"; onClicked: Preferences.set("appearance", "density", "compact") }
                    Button { text: "Comfortable"; checked: Preferences.appearance.density === "comfortable"; onClicked: Preferences.set("appearance", "density", "comfortable") }
                }
                Text { text: "Text size: " + Math.round(Preferences.appearance.textScale * 100) + "%"; color: Theme.textSecondary; font.pixelSize: Theme.secondarySize; font.family: Theme.label }
                Slider { width: parent.width; accessibleName: "Text scale, 100 to 150 percent"; value: (Preferences.appearance.textScale - 1) * 2; onMoved: v => Preferences.set("appearance", "textScale", Math.round((1 + v / 2) * 20) / 20) }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: ["full", "reduced", "disabled"]
                        Button {
                            required property string modelData
                            text: "Motion: " + modelData
                            checked: Preferences.motion.mode === modelData
                            onClicked: Preferences.set("motion", "mode", modelData)
                        }
                    }
                }
                Text { text: "Import or export preferences"; color: Theme.textPrimary; font.pixelSize: Theme.bodySize; font.family: Theme.label }
                StatusView { width: parent.width; message: "Preferences include no passwords or clipboard contents."; detail: "Import replaces all preference sections. Use a separate absolute filename for export." }
                Field { id: file; width: parent.width; placeholder: "/absolute/path/preferences.json" }
                Flow {
                    width: parent.width
                    spacing: 8
                    Button { text: "Export"; enabled: Preferences.ready && !Preferences.pending; onClicked: Preferences.exportFile(file.text) }
                    Button { text: "Import"; destructive: true; enabled: Preferences.ready && !Preferences.pending; onClicked: confirmation.visible = true }
                }
                Row {
                    id: confirmation
                    visible: false; spacing: 8
                    Button { text: "Replace preferences"; destructive: true; onClicked: { Preferences.importFile(file.text); confirmation.visible = false } }
                    Button { text: "Cancel"; onClicked: confirmation.visible = false }
                }
                Text { text: "Reset a section"; color: Theme.textPrimary; font.pixelSize: Theme.bodySize; font.family: Theme.label }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: ["appearance","effects","motion","sound","panels","launcher","notifications","idle","monitors","workspaces","calendar"]
                        Button { required property string modelData; text: modelData; onClicked: Preferences.reset(modelData) }
                    }
                }
                Text { text: "Dependencies"; color: Theme.textPrimary; font.pixelSize: Theme.bodySize; font.family: Theme.label }
                Text { width: contents.width; text: win.toolsSummary; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: Theme.textSecondary; font.family: Theme.label; font.pixelSize: Theme.secondarySize }
                StatusView { width: parent.width; message: "Availability means the executable was found."; detail: "Hardware support, permissions and running services require separate checks. Common controls are in Settings; advanced configuration opens a native tool." }
            }
        }
    }
}
