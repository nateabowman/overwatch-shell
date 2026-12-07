import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import qs.core
import qs.services
Column {
    id: root
    property string page: "Appearance"
    function findTarget(name) {
        function walk(item) {
            if (item.objectName==="setting-"+name && item.visible) return item
            for (var child of item.children || []) { var found=walk(child); if (found) return found }
            return null
        }
        return walk(root)
    }
    property var authentication: null
    property string formError: ""
    onPageChanged: { formError=""; authentication=null; password.text=""; BluetoothService.endDiscovery() }
    Connections { target: Shell; function onOpenChanged() { if (Shell.open!=="settings") { root.authentication=null; password.text=""; BluetoothService.endDiscovery() } } }
    Connections { target: Network; function onAuthenticationRequested(network) { root.authentication=network; password.text=""; password.forceActiveFocus() } }
    spacing: 12
    Text { width: parent.width; text: Theme.t("TERMINAL CONFIG · ","")+root.page; color: Theme.textPrimary; font.family: Theme.label; font.pixelSize: Theme.bodySize+6; wrapMode: Text.Wrap }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Appearance"
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["Classic","Minimal","Operational","Cinematic"]; Button { required property string modelData; objectName: modelData==="Classic" ? "setting-atmosphere" : ""; text: modelData==="Classic" ? "Classic Combine" : modelData; checked: Preferences.appearance.atmosphere===modelData; onClicked: Preferences.preset(modelData) } }
        }
        StatusView { width: parent.width; message: "Classic Combine restores the original terminal atmosphere."; detail: "Presets set effects and sound modes. Individual controls override them. Minimal is quiet; Operational is restrained; Stealth keeps the neutral appearance." }
        Button { objectName: "setting-stealth"; text: Assets.stealth ? "Stealth on" : "Stealth off"; checked: Assets.stealth; onClicked: Assets.stealth=!Assets.stealth }
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["compact","comfortable"]; Button { required property string modelData; text: modelData; checked: Preferences.appearance.density===modelData; onClicked: Preferences.set("appearance","density",modelData) } }
            Button { objectName: "setting-wallpaper"; text: "Next wallpaper"; onClicked: Shell.wallpaperStep(1) }
            Button { text: "Previous wallpaper"; onClicked: Shell.wallpaperStep(-1) }
        }
        StatusView { width: parent.width; message: "Event sound volume"; detail: "Independent of application and system volume." }
        Slider { objectName: "setting-sound-volume"; width: parent.width; accessibleName: "Event sound volume"; value: Preferences.sound.volume; onMoved: value => Preferences.set("sound","volume",value) }
        EffectsDashboard { }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Panels"
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["top","bottom"]; Button { required property string modelData; text: "Taskbar "+modelData; checked: Preferences.panels.taskbarPosition===modelData; onClicked: Preferences.set("panels","taskbarPosition",modelData) } }
            Button { objectName: "setting-taskbar-autohide"; text: "Auto-hide"; checked: Preferences.panels.autoHide; onClicked: Preferences.set("panels","autoHide",!Preferences.panels.autoHide) }
            Button { objectName: "setting-taskbar-grouping"; text: "Group windows by application"; checked: Preferences.panels.groupApplications; onClicked: Preferences.set("panels","groupApplications",!Preferences.panels.groupApplications) }
        }
        Text { text: "Taskbar size: "+Preferences.panels.taskbarSize; color: Theme.textSecondary; font.pixelSize: Theme.secondarySize }
        Slider { objectName: "setting-taskbar-size"; width: parent.width; accessibleName: "Taskbar size, 32 to 72 pixels"; value: (Preferences.panels.taskbarSize-32)/40; onMoved: value => Preferences.set("panels","taskbarSize",Math.round(32+value*40)) }
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["all","current","primary"]; Button { required property string modelData; text: modelData+" monitor"; checked: Preferences.panels.monitorPolicy===modelData; onClicked: Preferences.set("panels","monitorPolicy",modelData) } }
        }
        StatusView { width: parent.width; message: "Current monitor filters each taskbar to its own windows. Primary uses the first connected screen."; detail: Preferences.panels.groupApplications ? "Left-click an application group to switch windows; right-click for actions." : "Each window has its own taskbar button. Left-click switches or restores, middle-click closes, and right-click maximizes. Use the Menu key or Shift+F10 for window actions." }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Launcher"
        StatusView { width: parent.width; message: "Favorites and recent shell launches are saved."; detail: "Right-click a result or press Shift+F10 for desktop actions. Start queries with = for arithmetic and > for a command review." }
        Button { objectName: "setting-file-search"; text: "Filename search"; checked: Preferences.launcher.fileSearch; onClicked: Preferences.set("launcher","fileSearch",!Preferences.launcher.fileSearch) }
        Field { id: folder; width: parent.width; placeholder: "Add an absolute search folder" }
        Button { text: "Add folder"; onClicked: { if (folder.text.startsWith("/") && Preferences.launcher.folders.indexOf(folder.text)<0) { Preferences.set("launcher","folders",Preferences.launcher.folders.concat([folder.text])); folder.text="" } } }
        Repeater { model: Preferences.launcher.folders; Button { required property string modelData; width: root.width; text: "Remove "+modelData; onClicked: Preferences.set("launcher","folders",Preferences.launcher.folders.filter(path => path!==modelData)) } }
        StatusView { width: parent.width; message: "Clipboard pins persist privately on this account."; detail: "Pins are stored separately from preferences and are excluded from preference exports. Delete a pin to remove its saved contents." }
        Button { text: "Open clipboard"; onClicked: Shell.toggle("clipboard") }
        Button { text: "Open emoji picker"; onClicked: Shell.toggle("emoji") }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Workspaces"
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["preserve","floating","tiling"]; Button { required property string modelData; objectName: modelData==="preserve" ? "setting-window-mode" : ""; text: "New windows: "+modelData; checked: Preferences.workspaces.newWindowMode===modelData; onClicked: { Displays.request({action:"windowMode",mode:modelData}) } } }
        }
        StatusView { width: parent.width; message: "Mode rules apply to new windows."; detail: "The generated OVERWATCH snippet is loaded after the existing shell configuration. Existing windows require a separate action." }
        Button { text: "Convert existing windows to floating"; onClicked: convert.visible=true }
        Flow { id: convert; width: parent.width; spacing: 8; visible: false
            Button { text: "Convert now"; onClicked: { Windows.act("float-all"); convert.visible=false } }
            Button { text: "Cancel"; onClicked: convert.visible=false }
        }
        Button { text: "Workspace overview"; onClicked: Shell.toggle("overview") }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Motion and accessibility"
        Flow { width: parent.width; spacing: 8
            Repeater { model: ["full","reduced","disabled"]; Button { required property string modelData; objectName: modelData==="full" ? "setting-motion" : ""; text: modelData; checked: Preferences.motion.mode===modelData; onClicked: Preferences.set("motion","mode",modelData) } }
        }
        StatusView { width: parent.width; message: "Text size: "+Math.round(Preferences.appearance.textScale*100)+"%"; detail: "Tab moves between controls. Enter and Space activate buttons. Arrow keys, Home and End adjust sliders." }
        Slider { objectName: "setting-text-size"; width: parent.width; accessibleName: "Text size, 100 to 150 percent"; value: (Preferences.appearance.textScale-1)*2; onMoved: value => Preferences.set("appearance","textScale",Math.round((1+value/2)*20)/20) }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Displays"
        StatusView { width: parent.width; message: Displays.message || "Connected displays"; failure: Displays.state==="failure"; detail: "Trials revert after 15 seconds even if the shell exits. Only the OVERWATCH-owned Hyprland snippet is saved." }
        Button { objectName: "setting-displays"; text: "Refresh displays"; onClicked: Displays.refresh() }
        Flow { width: parent.width; spacing: 8; visible: Displays.trial
            Button { text: "Keep ("+Displays.remaining+"s)"; onClicked: Displays.confirm() }
            Button { text: "Revert"; onClicked: Displays.revert() }
        }
        Repeater {
            model: Displays.monitors
            Column {
                id: monitor; required property var modelData; width: root.width; spacing: 8
                StatusView { width: parent.width; message: monitor.modelData.name; detail: monitor.modelData.width+" × "+monitor.modelData.height+" · scale "+monitor.modelData.scale }
                Flow { width: parent.width; spacing: 6
                    Repeater { model: [1,1.25,1.5,1.6,2]; Button { required property real modelData; text: "Scale "+modelData; enabled: !Displays.pending && !Displays.trial; onClicked: Displays.apply(monitor.modelData.name,"current",modelData) } }
                }
                Field { id: mode; width: parent.width; placeholder: "Mode, e.g. 1920x1080@60.00Hz" }
                Button { text: "Try mode"; enabled: !Displays.pending && !Displays.trial; onClicked: Displays.apply(monitor.modelData.name,mode.text,monitor.modelData.scale) }
            }
        }
        StatusView { width: parent.width; visible: !Displays.monitors.length; message: "Display information unavailable"; detail: "Requires hyprctl and a running Hyprland session." }
    }
    Button { text: "Retry display service"; visible: root.page==="Displays" && (!Displays.available || Displays.state==="failure"); onClicked: Displays.retry() }
    ShortcutGuide { width: parent.width; visible: root.page==="Shortcuts" }

    Column {
        width: parent.width; spacing: 12; visible: root.page==="Audio"
        StatusView { width: parent.width; visible: !Audio.ready; message: "PipeWire unavailable"; detail: "Check PipeWire and WirePlumber. Device controls appear when the service connects." }
        Repeater {
            model: root.page === "Audio" && Shell.open === "settings" ? Audio.itemNames : []
            Column {
                required property string modelData; readonly property var device: Audio.device(modelData); width: root.width; spacing: 6
                Text { width: parent.width; text: device ? device.description || device.name : modelData; color: Theme.textPrimary; font.pixelSize: Theme.bodySize; elide: Text.ElideRight }
                Flow { width: parent.width; spacing: 8
                    Button { text: !device ? "Device removed" : device.isStream ? "Application" : device.isSink ? "Use output" : "Use microphone"; enabled: !!device && !device.isStream; onClicked: Audio.select(device) }
                    Button { text: device && device.audio && device.audio.muted ? "Unmute" : "Mute"; enabled: !!device && !!device.audio; onClicked: Audio.mute(device) }
                }
                Slider { width: parent.width; accessibleName: device ? device.description || device.name : modelData; value: device && device.audio ? device.audio.volume : 0; enabled: !!device && !!device.audio; onMoved: value => Audio.volume(device,value) }
            }
        }
        Button { objectName: "setting-audio"; text: "Advanced audio (pavucontrol)"; onClicked: Quickshell.execDetached(["pavucontrol"]) }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Network"
        StatusView { width: parent.width; message: Network.pending ? "NetworkManager is working…" : Network.message; failure: Network.state==="failure"; detail: "Passwords are used only for this operation. Enterprise Wi-Fi uses the native NetworkManager editor." }
        Flow { width: parent.width; spacing: 8
            Button { objectName: "setting-network"; text: Network.wifiOn ? "Turn Wi-Fi off" : "Turn Wi-Fi on"; enabled: !Network.pending; onClicked: Network.run({action:"radio",enabled:!Network.wifiOn}) }
            Button { text: "Scan"; enabled: !Network.pending; onClicked: Network.run({action:"scan"}) }
            Button { text: "Retry"; enabled: !Network.pending; onClicked: Network.retry() }
            Button { text: "Cancel"; enabled: Network.pending; onClicked: { Network.cancel(); password.text="" } }
            Button { text: "Advanced (nmtui)"; onClicked: Quickshell.execDetached(["kitty","-e","nmtui"]) }
        }
        Repeater { model: root.page==="Network" && Shell.open==="settings" ? Network.saved : []; Button { required property var modelData; width: root.width; text: "Saved: "+modelData.name; enabled: !Network.pending; onClicked: Network.run({action:"saved",uuid:modelData.uuid}) } }
        Repeater { model: root.page==="Network" && Shell.open==="settings" ? Network.networks : []
            Button { required property var modelData; width: root.width; text: modelData.ssid+" · "+modelData.signal+"%"+(modelData.inUse ? " · connected" : ""); enabled: !Network.pending; onClicked: { if (modelData.inUse) Network.run({action:"disconnect",device:modelData.device}); else if (modelData.secure) root.authentication=modelData; else Network.run({action:"connect",ssid:modelData.ssid,device:modelData.device,security:""}) } }
        }
        Column { width: parent.width; spacing: 8; visible: root.authentication!==null
            StatusView { width: parent.width; message: root.authentication ? "Connect to "+root.authentication.ssid : "" }
            Field { id: password; width: parent.width; placeholder: "Wi-Fi password"; secret: true }
            Flow { width: parent.width; spacing: 8
                Button { text: "Connect"; onClicked: { var request={action:"connect",ssid:root.authentication.ssid,device:root.authentication.device,security:root.authentication.security,password:password.text}; Network.run(request); password.text=""; root.authentication=null } }
                Button { text: "Cancel"; onClicked: { password.text=""; root.authentication=null } }
            }
        }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Bluetooth"; objectName: "setting-bluetooth"; activeFocusOnTab: true
        StatusView { width: parent.width; message: BluetoothService.adapter ? BluetoothService.message || "Bluetooth adapter ready" : "No Bluetooth adapter"; failure: BluetoothService.state==="failure"; detail: "PIN entry and pairing confirmation require a system Bluetooth agent. Use the native manager for those prompts." }
        Flow { width: parent.width; spacing: 8
            Button { text: "Power"; enabled: !!BluetoothService.adapter; onClicked: BluetoothService.run("power") }
            Button { text: BluetoothService.adapter && BluetoothService.adapter.discovering ? "Stop discovery" : "Discover devices"; enabled: !!BluetoothService.adapter; onClicked: BluetoothService.run("discover") }
            Button { text: "Cancel pairing"; enabled: BluetoothService.pending; onClicked: BluetoothService.cancel() }
            Button { text: "Retry"; onClicked: BluetoothService.retry() }
            Button { text: "Advanced (blueman)"; onClicked: Quickshell.execDetached(["blueman-manager"]) }
        }
        Repeater { model: root.page==="Bluetooth" && Shell.open==="settings" ? BluetoothService.devices : []
            Column { required property var modelData; width: root.width; spacing: 6
                StatusView { width: parent.width; message: modelData.name; detail: (modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Unpaired")+(modelData.batteryAvailable ? " · battery "+Math.round(modelData.battery*100)+"%" : "") }
                Flow { width: parent.width; spacing: 8
                    Button { text: modelData.paired ? (modelData.connected ? "Disconnect" : "Connect") : "Pair"; enabled: !BluetoothService.pending; onClicked: BluetoothService.run(modelData.paired ? modelData.connected ? "disconnect" : "connect" : "pair",modelData) }
                    Button { text: "Remove"; enabled: modelData.paired && !BluetoothService.pending; onClicked: BluetoothService.run("forget",modelData) }
                }
            }
        }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Notifications"; objectName: "setting-notifications"; activeFocusOnTab: true
        Button { text: "Do not disturb"; checked: Notifs.dnd; onClicked: Notifs.dnd=!Notifs.dnd }
        Button { text: "Critical notifications bypass DND"; checked: Preferences.notifications.criticalBypass; onClicked: Preferences.set("notifications","criticalBypass",!Preferences.notifications.criticalBypass) }
        Button { text: "Scheduled DND"; checked: Preferences.notifications.scheduleEnabled; onClicked: Preferences.set("notifications","scheduleEnabled",!Preferences.notifications.scheduleEnabled) }
        Field { id: quietStart; width: parent.width; text: Preferences.notifications.quietStart; placeholder: "Quiet hours start HH:MM"; onAccepted: Preferences.set("notifications","quietStart",text) }
        Field { id: quietEnd; width: parent.width; text: Preferences.notifications.quietEnd; placeholder: "Quiet hours end HH:MM"; onAccepted: Preferences.set("notifications","quietEnd",text) }
        Button { text: "Open notification center"; onClicked: Shell.toggle("notifications") }
        Button { text: "Manage application notification rules"; onClicked: Shell.toggle("notifications") }
        Field { id: zone; width: parent.width; placeholder: "World clock zone, e.g. America/New_York" }
        Button { text: "Add world clock"; onClicked: { Preferences.set("calendar","zones",Preferences.calendar.zones.concat([zone.text])); zone.text="" } }
        Repeater { model: Preferences.calendar.zones; Button { required property string modelData; text: "Remove clock: "+modelData; onClicked: Preferences.set("calendar","zones",Preferences.calendar.zones.filter(value => value!==modelData)) } }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Power and session"; objectName: "setting-power"; activeFocusOnTab: true
        StatusView { width: parent.width; message: UPower.displayDevice ? "Battery "+Math.round(UPower.displayDevice.percentage*100)+"%" : "Battery unavailable"; detail: UPower.onBattery ? "Running on battery" : "External power or battery service unavailable" }
        Flow { width: parent.width; spacing: 8
            Repeater { model: root.page==="Power and session" && Shell.open==="settings" ? Power.profiles : []; Button { required property string modelData; text: modelData; checked: Power.profile===modelData; onClicked: Power.setProfile(modelData) } }
        }
        Repeater { model: root.page==="Power and session" && Shell.open==="settings" ? Power.brightnessDevices : []
            Column { required property var modelData; width: root.width; spacing: 6
                Text { text: "Brightness: "+modelData.name; color: Theme.textPrimary; font.pixelSize: Theme.bodySize }
                Slider { width: parent.width; value: modelData.value; accessibleName: "Brightness "+modelData.name; onMoved: value => { Power.selectedDevice=modelData.name; Power.brightness(value) } }
            }
        }
        Button { text: "Idle actions enabled"; checked: Preferences.idle.enabled; onClicked: Preferences.set("idle","enabled",!Preferences.idle.enabled) }
        Repeater { model: ["dimAfter","lockAfter","offAfter","sleepAfter"]
            Row { required property string modelData; width: root.width; spacing: 8
                Text { width: Math.min(200*Theme.textScale,parent.width*0.45); text: ({dimAfter:"Dim screen",lockAfter:"Lock screen",offAfter:"Turn screen off",sleepAfter:"Suspend on battery"})[modelData]; wrapMode: Text.Wrap; color: Theme.textSecondary; font.pixelSize: Theme.secondarySize; anchors.verticalCenter: parent.verticalCenter }
                Field { width: parent.width-Math.min(200*Theme.textScale,parent.width*0.45)-8; text: String(Preferences.idle[modelData]); placeholder: "Seconds"; onAccepted: { if (!Preferences.set("idle",modelData,Number(text))) { root.formError="Enter seconds in the valid timeout order."; text=String(Preferences.idle[modelData]) } else root.formError="" } }
            }
        }
        StatusView { width: parent.width; message: "Idle timeouts must follow dim ≤ lock ≤ screen off ≤ suspend."; detail: "Idle inhibitors and Stay awake are respected. Automatic suspend is limited to battery operation." }
        Flow { width: parent.width; spacing: 8
            Button { text: "Session menu"; onClicked: Shell.toggle("session") }
            Button { text: Recording.active ? "Stop recording" : "Record current monitor"; onClicked: Recording.active ? Recording.stop() : Recording.start() }
        }
        Field { width: parent.width; text: Recording.directory; placeholder: "Recording directory"; onAccepted: Recording.directory=text }
        StatusView { width: parent.width; message: Recording.state; detail: Recording.message || Recording.output; failure: Recording.state==="failure" }
    }
    Column {
        width: parent.width; spacing: 12; visible: root.page==="Diagnostics"; objectName: "setting-diagnostics"; activeFocusOnTab: true
        StatusView { width: parent.width; message: Preferences.status; detail: Preferences.path; failure: !!Preferences.failure }
        Button { text: "Preferences import/export and dependency report"; onClicked: Shell.toggle("diagnostics") }
    }
    StatusView { width: parent.width; message: root.formError; failure: true; visible: root.formError.length>0 }
    StatusView { width: parent.width; message: Preferences.status; failure: true; visible: !!Preferences.failure || !Preferences.available }
    StatusView { width: parent.width; visible: Displays.state!=="idle" && root.page==="Workspaces"; message: Displays.state; detail: Displays.message; failure: Displays.state==="failure" }
    StatusView { width: parent.width; visible: Operations.state!=="idle"; message: Operations.label+": "+Operations.state; detail: Operations.message; failure: Operations.state==="failure" }
    Button { text: "Retry failed operation"; visible: Operations.state==="failure"; onClicked: Operations.retry() }
    Button { text: "Reset this preference section"; visible: ["Appearance","Panels","Launcher","Workspaces","Notifications"].indexOf(root.page)>=0; onClicked: Preferences.reset(root.page.toLowerCase()) }
}
