pragma Singleton
import QtQuick
import Quickshell
Singleton {
    id: root
    property bool waitingForLock: false
    property string message: ""
    function run(action) {
        if (action === "suspend") {
            waitingForLock=true; message="Securing the session before suspend…"
            Shell.lockRequested()
            if (Shell.lockSecure) suspend()
            else lockTimeout.restart()
        } else if (["logout","reboot","poweroff"].indexOf(action)>=0) Operations.run("Session "+action,["python3",Qt.resolvedUrl("../scripts/session.py").toString().replace("file://",""),action])
    }
    function suspend() { lockTimeout.stop(); waitingForLock=false; message=""; Operations.run("Session suspend",["python3",Qt.resolvedUrl("../scripts/session.py").toString().replace("file://",""),"suspend"]) }
    Connections { target: Shell; function onLockSecureChanged() { if (Shell.lockSecure && root.waitingForLock) root.suspend() } }
    Timer { id: lockTimeout; interval: 5000; onTriggered: { root.waitingForLock=false; root.message="Lock acquisition failed; suspend was cancelled" } }
}
