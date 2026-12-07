import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
Flickable {
    id:root;clip:true;contentHeight:column.implicitHeight
    Column {
        id:column;width:root.width;spacing:14
        Heading { text:"OPERATING PARAMETERS" }
        Label { width:parent.width;text:Preferences.status;color:Preferences.failure ? Theme.critical : Theme.muted }
        Label { text:"Text scale" }
        Flow { width:parent.width;spacing:6
            Repeater { model:[1,1.25,1.5];Button { required property real modelData;text:Math.round(modelData*100)+"%";checkedStyle:Preferences.values.appearance.textScale===modelData;onClicked:Preferences.set("appearance","textScale",modelData) } }
        }
        Label { text:"Motion" }
        Flow { width:parent.width;spacing:6
            Repeater { model:["full","reduced","disabled"];Button { required property string modelData;text:modelData;checkedStyle:Preferences.values.motion.mode===modelData;onClicked:Preferences.set("motion","mode",modelData) } }
        }
        Flow { width:parent.width;spacing:6
            Button { text:"Quiet work: "+(Magi.quiet ? "On" : "Off");onClicked:Magi.command("quiet","toggle") }
            Button { text:"Critical bypass: "+(Preferences.values.notifications.criticalBypass ? "On" : "Off");onClicked:Preferences.set("notifications","criticalBypass",!Preferences.values.notifications.criticalBypass) }
            Button { text:"Shell tones: "+(Preferences.values.sound.enabled ? "On" : "Muted");onClicked:Preferences.set("sound","enabled",!Preferences.values.sound.enabled) }
            Button { text:"Tone −";onClicked:Preferences.set("sound","volume",Math.max(0,Preferences.values.sound.volume-0.1)) }
            Button { text:"Tone +";onClicked:Preferences.set("sound","volume",Math.min(1,Preferences.values.sound.volume+0.1)) }
        }
        Label { text:"Shell tone level: "+Math.round(Preferences.values.sound.volume*100)+"% · application audio is separate";width:parent.width }
        Flow { width:parent.width;spacing:6
            Button { text:"Expansive overview: "+(Preferences.values.panels.expansive ? "On" : "Off");onClicked:Preferences.set("panels","expansive",!Preferences.values.panels.expansive) }
            Button { text:"Layout: "+Preferences.values.appearance.layout;onClicked:Preferences.set("appearance","layout",Preferences.values.appearance.layout==="compact" ? "wide" : "compact") }
            Button { text:"Initialization: "+(Preferences.values.initialization.enabled ? "On" : "Off");onClicked:Preferences.set("initialization","enabled",!Preferences.values.initialization.enabled) }
            Button { text:"Replay initialization";onClicked:{Magi.initializing=true;Magi.close()} }
        }
        Label { text:"Overview secondary monitors (none selected means invoking monitor only)";width:parent.width }
        Flow { width:parent.width;spacing:6
            Repeater { model:Quickshell.screens;Button { required property var modelData;text:modelData.name;checkedStyle:Preferences.values.panels.monitors.includes(modelData.name);onClicked:{var names=Preferences.values.panels.monitors.slice();names=names.includes(modelData.name) ? names.filter(n=>n!==modelData.name) : names.concat([modelData.name]);Preferences.set("panels","monitors",names)} } }
        }
        Label { text:"Station labels preserve existing workspace IDs and layouts";width:parent.width }
        Repeater { model:Windows.stations;Row { required property var modelData;spacing:8;width:column.width
            Label { text:String(modelData.id);width:35;anchors.verticalCenter:parent.verticalCenter }
            Field { width:Math.max(100,parent.width-150);text:Windows.label(modelData.id);maximumLength:48;onEditingFinished:{var labels=Object.assign({},Preferences.values.stations.labels);labels[String(modelData.id)]=text;Preferences.set("stations","labels",labels)} }
        } }
        Flow { width:parent.width;spacing:6
            Button { text:"Idle: "+(Preferences.values.idle.enabled ? "On" : "Off");onClicked:Preferences.set("idle","enabled",!Preferences.values.idle.enabled) }
            Button { text:"Idle inhibitor: "+(Magi.caffeine ? "On" : "Off");onClicked:Magi.caffeine=!Magi.caffeine }
        }
        Repeater { model:["lockAfter","offAfter","sleepAfter"];Row { required property string modelData;spacing:8;width:column.width
            Label { text:({lockAfter:"Lock after (s)",offAfter:"Screen off (s)",sleepAfter:"Suspend after (s)"})[modelData];width:190*Theme.scale;anchors.verticalCenter:parent.verticalCenter }
            Field { width:110;text:String(Preferences.values.idle[modelData]);validator:IntValidator { bottom:30;top:86400 }
onEditingFinished:Preferences.set("idle",modelData,Number(text)) }
        } }
        Label { text:"Device controls" }
        Flow { width:parent.width;spacing:6
            Button { text:"Output −";enabled:Devices.audioReady;onClicked:Devices.volume(Devices.sink,-0.05) }
            Button { text:"Output +";enabled:Devices.audioReady;onClicked:Devices.volume(Devices.sink,0.05) }
            Button { text:"Output mute";enabled:Devices.audioReady;onClicked:Devices.mute(Devices.sink) }
            Button { text:"Microphone mute";enabled:Devices.audioReady;onClicked:Devices.mute(Devices.source) }
            Button { text:"Brightness −";onClicked:Devices.action("Brightness",["brightness","5%-"]) }
            Button { text:"Brightness +";onClicked:Devices.action("Brightness",["brightness","+5%"]) }
            Button { text:"Network settings";onClicked:Devices.action("Network",["network"]) }
            Button { text:"Bluetooth settings";onClicked:Devices.action("Bluetooth",["bluetooth"]) }
        }
        Label { width:parent.width;text:Devices.audioReady && Devices.sink && Devices.sink.audio ? "Output: "+Devices.sink.description+" · "+Math.round(Devices.sink.audio.volume*100)+"%"+(Devices.sink.audio.muted ? " · Muted" : "") : "Audio unavailable" }
        Repeater { model:Devices.outputs;Button { required property var modelData;text:"Use output: "+modelData.description;onClicked:Devices.select(modelData) } }
        Repeater { model:Devices.inputs;Button { required property var modelData;text:"Use microphone: "+modelData.description;onClicked:Devices.select(modelData) } }
        Label { width:parent.width;text:Devices.battery && Devices.battery.isPresent ? "Battery: "+Math.round(Devices.battery.percentage*100)+"%" : "Battery unavailable" }
        Repeater { model:Devices.players;Row { required property var modelData;spacing:6
            Label { text:modelData.identity+": "+modelData.trackTitle;width:250;elide:Text.ElideRight;maximumLineCount:1 }
            Button { text:"Previous";enabled:modelData.canGoPrevious;onClicked:if(!Magi.fixture)modelData.previous() }
            Button { text:"Play / pause";enabled:modelData.canTogglePlaying;onClicked:if(!Magi.fixture)modelData.togglePlaying() }
            Button { text:"Next";enabled:modelData.canGoNext;onClicked:if(!Magi.fixture)modelData.next() }
        } }
        Button { text:"Refresh device observations";onClicked:Telemetry.discover() }
    }
}
