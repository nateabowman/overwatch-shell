import QtQuick
import qs.core

// Retains the window through closing. Behaviors retarget from current values.
// Keyboard capture follows requested, never the fading surface.
QtObject {
    id: root
    property bool requested: false
    property real progress: requested ? 1 : 0
    readonly property bool retained: requested || progress > 0
    readonly property bool interactive: requested
    readonly property string phase: requested ? (progress >= 1 ? "open" : "opening") : (progress <= 0 ? "closed" : "closing")
    Behavior on progress {
        enabled: Theme.surfaceDuration > 0
        NumberAnimation { duration: Theme.surfaceDuration; easing.type: Easing.OutCubic }
    }
}
