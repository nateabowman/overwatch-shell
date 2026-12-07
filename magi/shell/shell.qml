//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import "views"
ShellRoot {
    id:root
    property bool stopping:false
    function finishStop(){if(stopping && !Preferences.pending && !Preferences.dirty && !Preferences.queue.length && !Preferences.inFlight)Qt.quit()}
    Connections { target:Magi;function onStopRequested(){if(!Magi.locked){root.stopping=true;Preferences.flush();Qt.callLater(root.finishStop)}} }
    Connections { target:Preferences;function onPendingChanged(){Qt.callLater(root.finishStop)} }
    Timer { interval:5000;running:root.stopping;onTriggered:{root.stopping=false;Operations.state="failure";Operations.label="Stop";Operations.message="Preferences did not finish saving; shell remains running"} }
    Variants {
        model:Quickshell.screens
        Scope {
            required property var modelData
            id:perScreen
            PanelWindow {
                id:stationWindow
                screen:perScreen.modelData;anchors { top:true;bottom:true;left:true;right:true }
color:Theme.base;exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Bottom
                Desktop { anchors.fill:parent;screen:perScreen.modelData }
                IdleInhibitor { window:stationWindow;enabled:Magi.caffeine }
            }
            PanelWindow {
                screen:perScreen.modelData;anchors { top:true;left:true;right:true }
implicitHeight:52*Theme.scale;exclusiveZone:implicitHeight;color:"transparent"
                mask:Region {}
WlrLayershell.layer:WlrLayer.Top
            }
            PanelWindow {
                screen:perScreen.modelData;anchors { top:true;bottom:true;left:true }
margins.top:52*Theme.scale
                implicitWidth:(Preferences.values.appearance.layout==="wide" ? 200 : 158)*Theme.scale;exclusiveZone:implicitWidth;color:"transparent";mask:Region {}
WlrLayershell.layer:WlrLayer.Top
            }
            PanelWindow {
                id:overviewSurface
                screen:perScreen.modelData
                readonly property var invoking:Magi.route(Quickshell.screens)
                readonly property bool controls:invoking===screen
                readonly property bool requested:!Magi.locked && Magi.page!=="" && (controls || (Magi.page==="overview" && Preferences.values.panels.expansive && Preferences.values.panels.monitors.includes(screen.name)))
                visible:life.retained;anchors { top:true;bottom:true;left:true;right:true }
color:"transparent";exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Overlay
                WlrLayershell.keyboardFocus:life.interactive && controls ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                PanelLifecycle { id:life;requested:overviewSurface.requested }
                Loader { anchors.fill:parent;active:life.retained;opacity:life.progress;sourceComponent:Component { CommandSurface { controls:overviewSurface.controls;enabled:life.interactive } } }
            }
            PanelWindow {
                screen:perScreen.modelData;visible:Magi.initializing && !Magi.locked;anchors { top:true;bottom:true;left:true;right:true }
color:Theme.base;exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Overlay;WlrLayershell.keyboardFocus:WlrKeyboardFocus.OnDemand
                Initialization { anchors.fill:parent }
            }
            PanelWindow {
                screen:perScreen.modelData;visible:!Magi.locked && Notifications.popups.length>0 && Magi.route(Quickshell.screens)===screen
                anchors { top:true;right:true }
margins { top:68;right:20 }
implicitWidth:420*Theme.scale;implicitHeight:320*Theme.scale;color:Theme.base;exclusionMode:ExclusionMode.Ignore
                WlrLayershell.layer:WlrLayer.Overlay
                NotificationList { anchors { fill:parent;margins:12 }
popup:true }
            }
        }
    }
    Loader { active:!Magi.fixture;source:"views/Lock.qml" }
    Loader { active:!Magi.fixture;source:"views/Idle.qml" }
    Loader { active:!Magi.fixture;source:"services/Sounds.qml" }
}
