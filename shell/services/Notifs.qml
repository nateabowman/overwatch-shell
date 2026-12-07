pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root
    property var popups: []
    property var entries: []
    property var live: ({})
    property var notificationIds: ({})
    property var expirationTimers: ({})
    property bool dnd: Preferences.notifications.dnd
    property string message: ""
    property bool available: false
    property bool dirty: false
    property bool pending: false
    readonly property QtObject history: QtObject { readonly property var values: root.entries }
    readonly property bool scheduledDnd: {
        if (!Preferences.notifications.scheduleEnabled) return false
        var current=Qt.formatDateTime(clock.date,"HH:mm"),start=Preferences.notifications.quietStart,end=Preferences.notifications.quietEnd
        return start===end ? false : start<end ? current>=start && current<end : current>=start || current<end
    }
    onDndChanged: Preferences.set("notifications","dnd",dnd)
    Connections { target: Preferences; function onValuesChanged() { root.dnd=Preferences.notifications.dnd; if (root.entries.length>Preferences.notifications.historyLimit) { root.entries=root.entries.slice(0,Preferences.notifications.historyLimit); root.changed() } } }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    signal arrived(var n)
    function rule(app) { return Preferences.notifications.appRules[app] || {popup:true,history:true,sound:true} }
    function setRule(app,key,value) { var rules=JSON.parse(JSON.stringify(Preferences.notifications.appRules)); rules[app]=rule(app); rules[app][key]=value; Preferences.set("notifications","appRules",rules) }
    function actions(id) { return live[id] ? live[id].actions : [] }
    function groups() {
        var output=[],byApp={}
        for (var entry of entries) {
            var app=entry.appName || "Unknown application"
            if (!byApp[app]) { byApp[app]={app:app,entries:[]}; output.push(byApp[app]) }
            byApp[app].entries.push(entry)
        }
        return output
    }
    function changed() { dirty=true; saveTimer.restart() }
    function drop(n) { popups=popups.filter(p => p!==n) }
    function cancelExpiration(id, notification) {
        var timer=expirationTimers[id]
        if (!timer || (notification && timer.notification!==notification)) return
        var timers=Object.assign({},expirationTimers); delete timers[id]; expirationTimers=timers
        timer.stop(); timer.destroy()
    }
    function armExpiration(id, notification) {
        cancelExpiration(id)
        var timers=Object.assign({},expirationTimers)
        timers[id]=expiration.createObject(root,{notification:notification,historyId:id})
        expirationTimers=timers
    }
    function dismiss(id) { if (live[id]) live[id].dismiss(); entries=entries.filter(n => n.id!==id); changed() }
    function clearAll() {
        var current=server.trackedNotifications.values.slice()
        popups=[]; entries=[]
        for (var notification of current) notification.dismiss()
        changed()
    }
    function flush() {
        if (!available || pending || !dirty) return
        dirty=false; pending=true
        worker.write(JSON.stringify({action:"save",entries:entries})+"\n")
    }
    function retry() { if (!worker.running) worker.running=true; else { dirty=true; flush() } }
    Timer { id: saveTimer; interval: 400; onTriggered: root.flush() }
    Process {
        id: worker
        command: ["python3",Qt.resolvedUrl("../scripts/notification-history.py").toString().replace("file://","")]
        stdinEnabled: true; running: true
        onStarted: { root.available=true; root.pending=true; write(JSON.stringify({action:"load"})+"\n") }
        stdout: SplitParser { onRead: line => {
            try {
                var reply=JSON.parse(line)
                if (!reply.ok) { root.message=reply.message; root.dirty=true }
                else {
                    if (reply.entries && reply.action==="load") root.entries=root.entries.concat(reply.entries.filter(saved => !root.entries.some(entry => entry.id===saved.id))).slice(0,Preferences.notifications.historyLimit)
                    else if (reply.entries && !root.dirty) root.entries=reply.entries.slice(0,Preferences.notifications.historyLimit)
                    root.message=""
                }
                root.pending=false
                if (reply.ok && root.dirty) root.flush()
            } catch (error) { root.message="Notification history is unreadable"; root.pending=false }
        } }
        onExited: (code,status) => { root.available=false; root.pending=false; root.message="Notification history worker unavailable. Retry from notification center." }
    }
    Component {
        id: expiration
        Timer {
            property var notification
            property string historyId
            running: true
            interval: notification.expireTimeout>0 ? notification.expireTimeout : 6000
            onTriggered: {
                var timers=Object.assign({},root.expirationTimers); delete timers[historyId]; root.expirationTimers=timers
                if (notification) notification.expire()
                destroy()
            }
        }
    }
    NotificationServer {
        id: server
        actionsSupported: true; bodySupported: true; bodyMarkupSupported: false; imageSupported: true; keepOnReload: true
        onNotification: n => {
            var tracked=server.trackedNotifications.values.slice()
            if (tracked.length>=100) tracked[0].expire()
            n.tracked=true
            var id=root.notificationIds[String(n.id)] || String(Date.now())+":"+String(n.id)
            root.cancelExpiration(id)
            root.popups=root.popups.filter(p => String(p.id)!==String(n.id))
            var ids=Object.assign({},root.notificationIds); ids[String(n.id)]=id; root.notificationIds=ids
            var active=Object.assign({},root.live); active[id]=n; root.live=active
            n.closed.connect(() => {
                root.drop(n)
                root.cancelExpiration(id,n)
                if (root.live[id]===n) { var remaining=Object.assign({},root.live); delete remaining[id]; root.live=remaining; var ids=Object.assign({},root.notificationIds); delete ids[String(n.id)]; root.notificationIds=ids }
            })
            var preferences=root.rule(n.appName)
            if (preferences.history && Preferences.notifications.historyLimit>0) {
                var snapshot={id:id,appName:(n.appName || "Unknown application").slice(0,256),summary:(n.summary || "").slice(0,1024),body:(n.body || "").slice(0,8000),urgency:n.urgency,timestamp:Date.now()}
                root.entries=[snapshot].concat(root.entries.filter(entry => entry.id!==id)).slice(0,Preferences.notifications.historyLimit)
                root.changed()
            }
            var critical=n.urgency===NotificationUrgency.Critical && Preferences.notifications.criticalBypass
            if (preferences.popup && (!(root.dnd || root.scheduledDnd) || critical) && !Shell.locked) root.popups=root.popups.concat([n]).slice(-5)
            if (preferences.sound && (!(root.dnd || root.scheduledDnd) || critical) && !Shell.locked) root.arrived(n)
            if (n.expireTimeout!==0 && n.urgency!==NotificationUrgency.Critical) {
                root.armExpiration(id,n)
            }
        }
    }
}
