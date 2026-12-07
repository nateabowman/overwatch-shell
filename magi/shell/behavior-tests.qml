import QtQuick
import Quickshell
import qs.services
import "services/WindowModel.js" as Reducer
ShellRoot {
    id:root
    property int assertions:0
    function check(condition,name){assertions++;if(!condition)console.error("ASSERT FAILED "+name);else console.log("ASSERT PASS "+name)}
    Component.onCompleted:{
        if(!Magi.fixture){console.error("Fixture required");Qt.quit();return}
        check(Telemetry.display(null)==="Unavailable","Unavailable reading")
        check(Telemetry.display({available:true,observedAt:0,value:12}).includes("[stale]"),"Stale reading")
        check(Telemetry.display({available:true,observedAt:Telemetry.now,value:12})==="12","Current reading")
        var screens=[{name:"DP-1"},{name:"HDMI-A-1"}];Magi.monitorName="HDMI-A-1"
        check(Magi.route(screens)===screens[1],"Invoking monitor")
        check(Magi.route([screens[0]])===screens[0],"Hotplug fallback")
        check(Magi.route([])===null,"No monitor")
        var windows=[{address:"0xabc",mapped:true,title:"One",class:"Editor",workspace:{id:3,name:"3"},focusHistoryID:0},{address:"0xdef",mapped:true,title:"Two",class:"Browser",workspace:{id:7,name:"7"},focusHistoryID:1}]
        var first=Reducer.snapshot(windows,[]);var second=Reducer.snapshot(windows.slice().reverse(),first.order)
        check(second.order.join()===first.order.join(),"Stable identity order")
        check(second.list[0].wsId===3,"Preserved station ID")
        check(Reducer.snapshot([windows[1]],first.order).order.join()==="0xdef","Closed window removed")
        check(Magi.command("bad","").startsWith("ERROR"),"Invalid IPC rejected")
        Magi.command("quiet","on");check(Magi.quiet,"Quiet persisted snapshot")
        check(!Preferences.values.notifications.criticalBypass,"Critical bypass default disabled")
        Magi.locked=true;check(Magi.command("launcher","").startsWith("ERROR"),"Locked IPC rejected");check(JSON.parse(Magi.command("status","")).locked,"Actual lock status");Magi.locked=false
        Operations.fixture=false
        Operations.run("Expected failure",["/usr/bin/false"])
        Operations.run("Queued success",["/usr/bin/true"])
        Magi.initializing=true
    }
    Connections { target:Operations;function onCompleted(label,success){if(label==="Expected failure")root.check(!success && Operations.state==="failure","Operation failure visible");if(label==="Queued success")root.check(success,"Serialized queue advances after failure")} }
    Timer { interval:4300;running:true;onTriggered:{root.check(!Magi.initializing,"Initialization deadline");console.log("BEHAVIOR COMPLETE "+root.assertions);Qt.quit()} }
}
