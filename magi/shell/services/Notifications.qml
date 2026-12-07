pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
Singleton {
    id:root
    property var history: []
    property var popups: []
    property int serial:0
    function dismiss(entry) { var n=entry.notification===undefined ? entry : entry.notification;if(n){popups=popups.filter(p=>p!==n);n.dismiss()} }
    function clear() { var entries=history.slice();history=[];popups=[];entries.forEach(n=>{if(n.notification)n.notification.dismiss()}) }
    Connections { target:Magi;function onLockedChanged(){if(Magi.locked)root.popups=[]}function onQuietChanged(){if(Magi.quiet)root.popups=[]} }
    property var daemon: Magi.fixture ? null : server.createObject(root)
    Component {
        id:server
        NotificationServer {
            actionsSupported:true;bodySupported:true;bodyMarkupSupported:false;keepOnReload:true
            onNotification:n=>{
                n.tracked=true
                var key=++root.serial
                var entry={id:key,appName:n.appName,summary:n.summary,body:n.body,urgency:n.urgency,actions:n.actions,notification:n}
                n.closed.connect(()=>{root.history=root.history.map(e=>e.id===key ? Object.assign({},e,{notification:null,actions:[]}) : e);root.popups=root.popups.filter(x=>x!==n)})
                root.history=root.history.concat([entry]).slice(-Math.max(1,Preferences.values.notifications.historyLimit))
                if(Preferences.values.notifications.historyLimit===0)root.history=[]
                if(!Magi.locked && (!Magi.quiet || (Preferences.values.notifications.criticalBypass && n.urgency===NotificationUrgency.Critical)))root.popups=root.popups.concat([n]).slice(-3)
            }
        }
    }
    Timer { interval:8000;repeat:true;running:root.popups.length>0;onTriggered:root.popups=[] }
}
