pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var entries: []
    property string error: ""
    function search(query) {
        var q = query.toLowerCase()
        return entries.filter(item => !q || item.name.indexOf(q)>=0 || item.keywords.some(word => word.indexOf(q)>=0)).slice(0,100)
    }
    FileView {
        path: Qt.resolvedUrl("../assets/emoji.json").toString().replace("file://","")
        onLoaded: { try { root.entries = JSON.parse(text()) } catch (error) { root.error = "Emoji data is unreadable" } }
        onLoadFailed: root.error = "Bundled emoji data is missing"
    }
}
