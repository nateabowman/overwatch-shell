pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Calculator.js" as Calculator
import "SettingsCatalog.js" as SettingsCatalog

Singleton {
    id: root
    property string query: ""
    property var results: []
    property var files: []
    property string error: ""
    property bool pending: false
    property int generation: 0
    property var job: null
    readonly property var actions: [
        {name:"Settings", panel:"settings", group:"Settings"},
        {name:"Quick settings", panel:"control", group:"Actions"},
        {name:"Notifications", panel:"notifications", group:"Actions"},
        {name:"Workspace overview", panel:"overview", group:"Actions"},
        {name:"Calendar", panel:"calendar", group:"Actions"},
        {name:"Session", panel:"session", group:"Actions"},
        {name:"Diagnostics", panel:"diagnostics", group:"Settings"}
    ]
    function score(text, query) {
        var value = text.toLowerCase(), index = value.indexOf(query)
        if (index === 0) return 100
        if (index > 0) return value.charAt(index - 1) === " " ? 80 : 60 - Math.min(index,30)
        var next = 0
        for (var i = 0; i < value.length && next < query.length; i++) if (value[i] === query[next]) next++
        return next === query.length ? 10 : -1
    }
    function favorite(id) {
        var list = Preferences.launcher.favorites.slice()
        var index = list.indexOf(id)
        if (index < 0) list.push(id); else list.splice(index,1)
        Preferences.set("launcher","favorites",list)
        refresh()
    }
    function launched(id) {
        Preferences.set("launcher","recents",[id].concat(Preferences.launcher.recents.filter(item => item !== id)).slice(0,30))
    }
    function setQuery(value) {
        query = value; files = []; error = ""
        generation++
        if (job) { job.running = false; job = null }
        pending = false
        refresh()
        fileTimer.restart()
    }
    function refresh() {
        var q = query.trim().toLowerCase(), out = []
        if (q.startsWith(">")) {
            var command = query.trim().substring(1).trim()
            results = command.length ? [{name:"Review command", sub:command, command:command, group:"Commands", s:100}] : []
            return
        }
        if (q.startsWith("=")) {
            try { var answer = Calculator.calculate(q.substring(1)); results = [{name:answer, sub:"Copy result", copy:answer, group:"Calculator", s:100}]; error = "" }
            catch (exception) { results = []; error = exception.message }
            return
        }
        for (var action of actions) {
            if (!q || score(action.name,q)>=0) out.push({name:action.name,sub:action.group,group:action.group,panel:action.panel,s:q ? score(action.name,q) : -10})
        }
        if (q) for (var setting of SettingsCatalog.search(q)) out.push({name:setting.name,sub:setting.page,group:"Settings",setting:setting.id,s:Math.max(70,score(setting.name,q))})
        for (var entry of DesktopEntries.applications.values) {
            if (entry.noDisplay) continue
            var id = entry.id || entry.name
            var favorites = Preferences.launcher.favorites.indexOf(id) >= 0
            var recent = Preferences.launcher.recents.indexOf(id)
            var rank = q ? Math.max(score(entry.name,q),score(entry.genericName || "",q)-20,score((entry.categories || []).join(" "),q)-25) : 1
            if (rank < 0) continue
            out.push({name:entry.name,sub:entry.genericName || entry.comment || "",icon:entry.icon,entry:entry,id:id,favorite:favorites,
                      group:favorites ? "Favorites" : recent >= 0 ? "Recent" : "Applications",s:rank + (favorites ? 8 : recent>=0 ? 4 : 0)})
        }
        for (var path of files) out.push({name:path.split("/").pop(),sub:path,path:path,group:"Files",s:0})
        out.sort((a,b) => b.s-a.s || a.name.localeCompare(b.name))
        results = out.slice(0,100)
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root.refresh() } }
    Connections { target: Preferences; function onValuesChanged() { root.refresh() } }
    Timer {
        id: fileTimer; interval: 250
        onTriggered: {
            if (!Preferences.launcher.fileSearch || !Preferences.launcher.folders.length || root.query.trim().length < 2 || /^[>=]/.test(root.query.trim())) return
            root.pending = true
            root.job = searchJob.createObject(root, {token:root.generation, command:["python3",Qt.resolvedUrl("../scripts/file-search.py").toString().replace("file://",""),JSON.stringify({query:root.query.trim(),folders:Preferences.launcher.folders})]})
            root.job.running = true
        }
    }
    Component {
        id: searchJob
        Process {
            id: process
            property int token: 0
            stdout: StdioCollector {
                onStreamFinished: {
                    if (process.token !== root.generation) return
                    try { var response = JSON.parse(text); root.files = response.paths || []; root.error = response.ok ? "" : response.message; root.refresh() }
                    catch (error) { root.error = "File search failed" }
                    root.pending = false
                }
            }
            onExited: (code,status) => { if (token === root.generation) { root.pending = false; root.job = null }; destroy() }
        }
    }
}
