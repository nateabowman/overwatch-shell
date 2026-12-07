//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs.core
import qs.services
import "views"
import "auth" as Auth
ShellRoot {
    id:root
    property string page:Quickshell.env("MAGI_TEST_PAGE") || "desktop"
    Component.onCompleted:{
        if(!Magi.fixture){console.error("Harness requires MAGI_FIXTURE=1");Qt.quit();return}
        for(var file of ["shell.qml","views/Lock.qml","views/Idle.qml","views/Preview.qml","auth/greeter.qml"]){var component=Qt.createComponent(file);if(component.status===Component.Error){if(component.errorString().includes("No PanelWindow backend loaded"))console.log("UNVERIFIED panel backend: "+file);else console.error("COMPILE ERROR "+file+" / "+component.errorString())}else console.log("COMPILED "+file)}
        Magi.initializing=false
        var preferences=JSON.parse(JSON.stringify(Preferences.values));preferences.appearance.textScale=Number(Quickshell.env("MAGI_TEST_SCALE") || "1");preferences.motion.mode="reduced";Preferences.values=preferences
        Windows.stations=[{id:1,name:"1"},{id:3,name:"3"},{id:7,name:"7"}]
        Windows.list=[{address:"0xabc",title:"Source review — MAGI",cls:"Editor",wsId:1,floating:false},{address:"0xdef",title:"Operations manual",cls:"Browser",wsId:1,floating:false},{address:"0x123",title:"Terminal",cls:"Terminal",wsId:3,floating:true}]
        Windows.active=Windows.list[0]
        Magi.page=page==="desktop" || page==="initialization" || page==="lock" || page==="greeter" ? "" : page
        var now=Date.now()/1000
        function sample(value){return {available:true,observedAt:now,value:value,error:""}}
        Telemetry.compute={cpu:sample({percent:24.8,history:[12,24,18,30,25]}),memory:sample({used:12884901888,total:34359738368}),storage:sample({used:238370684928,total:1000204886016}),uptime:sample(20340)}
        Telemetry.connectivity={interfaces:sample([{name:"enp4s0",state:"UP",addresses:["192.0.2.12"],rxPerSecond:32768,txPerSecond:8192,wifiPercent:null}])}
        Telemetry.session={user:sample("fixture-user"),pam:sample({present:false}),quickshell:sample("Quickshell 0.3.1 / fixture"),compositor:sample({version:"Fixture — no compositor"})}
        Telemetry.devices={gpu:{available:false,observedAt:now,value:null,error:"Fixture has no GPU"},connections:sample(["Documentation link / fixture"]),bluetooth:sample({powered:false}),inhibitors:sample("Fixture: no system operations")}
        if(page==="notifications")Notifications.history=[{appName:"Harness",summary:"Isolated rendering",body:"This is a fixture notification. No desktop services are changed.",urgency:1,actions:[],dismiss:function(){}}]
    }
    FloatingWindow {
        id:window;visible:true;color:Theme.base
        implicitWidth:Number(Quickshell.env("MAGI_TEST_WIDTH") || "1280")
        implicitHeight:Number(Quickshell.env("MAGI_TEST_HEIGHT") || "720")
        Item {
            id:canvas;anchors.fill:parent
            Loader { anchors.fill:parent;sourceComponent:root.page==="desktop" ? desktop : root.page==="initialization" ? init : root.page==="greeter" || root.page==="lock" ? auth : command }
            Label { anchors { right:parent.right;bottom:parent.bottom;margins:8 }
text:"ISOLATED FIXTURE";color:Theme.muted;font.pixelSize:10 }
        }
        Timer { interval:1200;running:true;onTriggered:canvas.grabToImage(result=>{var path=Quickshell.env("MAGI_TEST_OUTPUT");if(path && result.saveToFile(path))console.log("CAPTURED "+path);else console.error("CAPTURE FAILED");Qt.quit()}) }
    }
    Component { id:desktop;Desktop {} }
    Component { id:init;Initialization {} }
    Component { id:command;CommandSurface {} }
    Component { id:auth;Auth.AuthForm { textScale:Theme.scale;lockMode:root.page==="lock";active:true;responseRequired:true;message:"Password: (fixture; authentication disabled)" } }
}
