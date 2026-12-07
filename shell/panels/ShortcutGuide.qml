import QtQuick
import qs.core
import qs.services
Column {
    id: root
    spacing: 10
    onVisibleChanged: if (visible) Shortcuts.refresh()
    StatusView { width: parent.width; message: Theme.t("COMMAND INDEX · Keyboard shortcuts","Keyboard shortcuts"); detail: Shortcuts.message }
    Field { id: query; objectName: "setting-shortcuts"; width: parent.width; placeholder: "Search actions, categories, or keys" }
    Button { text: "Refresh live bindings"; onClicked: Shortcuts.refresh() }
    readonly property var matches: Shortcuts.entries.filter(e => (e.name+" "+e.category+" "+e.binding).toLowerCase().indexOf(query.text.trim().toLowerCase())>=0)
    Repeater {
        model: root.matches
        StatusView { required property var modelData; width: root.width; message: modelData.category+" · "+modelData.name; detail: modelData.binding+" — "+modelData.source+(modelData.conflict ? " · CONFLICT" : ""); failure: modelData.conflict }
    }
    StatusView { width: parent.width; visible: !root.matches.length; message: "No matching shortcuts" }
    StatusView { width: parent.width; visible: Shortcuts.conflicts.length>0; message: "Conflicting keys"; detail: Shortcuts.conflicts.join("\n"); failure: true }
}
