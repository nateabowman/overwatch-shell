import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
Column {
    id:root
    spacing:16
    function bytes(n) { return (n/1073741824).toFixed(1)+" GiB" }
    Repeater {
        model:[{name:"MELCHIOR",role:"01 / COMPUTE",rows:[
            "CPU  "+Telemetry.display(Telemetry.compute.cpu,v=>v.percent.toFixed(1)+"%"),
            "MEM  "+Telemetry.display(Telemetry.compute.memory,v=>root.bytes(v.used)+" / "+root.bytes(v.total)),
            "DISK "+Telemetry.display(Telemetry.compute.storage,v=>root.bytes(v.used)+" / "+root.bytes(v.total)),
            "UP   "+Telemetry.display(Telemetry.compute.uptime,v=>(v/3600).toFixed(1)+" hours"),
            "GPU  "+Telemetry.display(Telemetry.devices.gpu,v=>v.map(g=>g.name+" "+g.percent+"% / "+(g.temperature===null ? "temperature unavailable" : g.temperature+"°C")).join("\n"))]},
            {name:"BALTHASAR",role:"02 / CONNECTIVITY",rows:[
            Telemetry.display(Telemetry.connectivity.interfaces,v=>v.map(i=>i.name+" · "+i.state+"\n"+i.addresses.join(" / ")+"\n↓ "+(i.rxPerSecond===null ? "warming" : (i.rxPerSecond/1024).toFixed(1)+" KiB/s")+" ↑ "+(i.txPerSecond===null ? "warming" : (i.txPerSecond/1024).toFixed(1)+" KiB/s")+(i.wifiPercent===null ? "" : " · Wi-Fi "+i.wifiPercent+"%")).join("\n\n")),
            "CONNECTIONS\n"+Telemetry.display(Telemetry.devices.connections,v=>v.join("\n")),
            "BLUETOOTH  "+Telemetry.display(Telemetry.devices.bluetooth,v=>v.powered ? "On" : "Off"),"Link observation only"]},
            {name:"CASPER",role:"03 / SESSION",rows:[
            "USER "+Telemetry.display(Telemetry.session.user),
            "LOCK "+(Magi.secure ? "Secured" : Magi.locked ? "Requested / awaiting compositor" : "Unlocked"),
            "PAM  "+Telemetry.display(Telemetry.session.pam,v=>v.present ? v.service+" available" : "Unavailable"),
            "IDLE "+(Magi.caffeine ? "Inhibited by MAGI" : Preferences.values.idle.enabled ? "Lock "+Preferences.values.idle.lockAfter+"s" : "Disabled"),
            Telemetry.display(Telemetry.session.quickshell),
            "HYPR "+Telemetry.display(Telemetry.session.compositor,v=>v.version || v.tag || v.commit),
            "SLEEP GUARD "+Magi.sleepGuard,
            "INHIBITORS\n"+Telemetry.display(Telemetry.devices.inhibitors)]}]
        Rectangle {
            required property var modelData
            width:root.width;height:body.implicitHeight+32;color:Theme.panel;border.color:Theme.line
            Column {
                id:body;anchors { left:parent.left;right:parent.right;top:parent.top;margins:16 }
spacing:9
                Label { text:modelData.role;color:Theme.muted;font.pixelSize:11*Theme.scale }
                Heading { text:modelData.name }
                Rectangle { width:parent.width;height:2;color:Theme.orange }
                Repeater { model:modelData.rows;Label { required property string modelData;width:body.width;text:modelData;color:text.indexOf("Unavailable")>=0 ? Theme.muted : Theme.text } }
                Canvas {
                    visible:modelData.name==="MELCHIOR";width:body.width;height:visible ? 38 : 0
                    property var samples:Telemetry.compute.cpu && Telemetry.compute.cpu.available ? Telemetry.compute.cpu.value.history : []
                    onSamplesChanged:requestPaint()
                    onPaint:{var c=getContext('2d');c.reset();c.strokeStyle=Theme.orange;c.beginPath();samples.forEach((s,i)=>{var x=i*width/59,y=height-s*height/100;if(i)c.lineTo(x,y);else c.moveTo(x,y)});c.stroke()}
                }
            }
        }
    }
}
