import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core
import qs.services

// One dispatch notice. Used by both the popup stack and the history panel.
Item {
    id: card
    required property var n
    property bool popup: true
    property bool expanded: popup
    readonly property var actions: popup && n ? n.actions : n ? Notifs.actions(n.id) : []
    function dismiss() { if (!n) return; if (popup) n.dismiss(); else Notifs.dismiss(n.id) }
    readonly property bool critical: n && n.urgency === NotificationUrgency.Critical
    readonly property color tone: critical ? Theme.red : Theme.teal
    implicitHeight: body.implicitHeight + 22

    Chamfer {
        anchors.fill: parent
        cut: 10; tl: false; br: false
        fillColor: Theme.panelSolid
        strokeColor: card.critical ? Theme.red : Theme.line
    }
    Image {
        anchors.fill: parent; anchors.margins: 1; anchors.rightMargin: 11
        visible: card.critical && status === Image.Ready && !Theme.stealth
        source: card.critical ? Assets.ui("panel_alert") : ""
        fillMode: Image.PreserveAspectCrop
        opacity: 0.26
    }
    Rectangle { x: 1; y: 1; width: 3; height: parent.height - 12; color: card.tone }

    Column {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 14; topMargin: 10 }
        spacing: 3

        Item {
            width: parent.width; height: Theme.controlHeight
            Label {
                text: Theme.stealth ? ((card.n && card.n.appName) || "Notification") : (card.critical ? "PRIORITY ALERT // " : "DISPATCH // ") + ((card.n && card.n.appName) || "UNKNOWN").toUpperCase()
                color: card.tone
                width: parent.width - dismissButton.width - 8
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
            }
            Button { id: dismissButton; anchors.right: parent.right; text: "Dismiss"; onClicked: card.dismiss() }
        }
        DecodeText {
            width: parent.width
            target: card.n ? card.n.summary : ""
            color: Theme.white
            font.family: Theme.label; font.pixelSize: Math.round(16 * Theme.textScale); font.weight: Font.DemiBold
            elide: Text.ElideRight
            stepMs: card.popup ? 22 : 1
            charsPerStep: card.popup ? 2 : 400
        }
        Text {
            width: parent.width
            visible: text.length > 0
            text: card.n ? card.n.body : ""
            color: Theme.text
            wrapMode: Text.Wrap
            maximumLineCount: card.expanded ? 100 : 3
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: Theme.mono; font.pixelSize: Math.round(12 * Theme.textScale)
        }
        Button { text: card.expanded ? "Collapse" : "Expand"; visible: !card.popup; onClicked: card.expanded=!card.expanded }
        Flow {
            width: parent.width
            spacing: 6
            topPadding: 4
            visible: card.actions.length > 0
            Repeater {
                model: card.actions
                delegate: Button {
                    required property var modelData
                    text: modelData.text
                    onClicked: modelData.invoke()
                }
            }
        }
    }

    TapHandler { acceptedButtons: Qt.RightButton; onTapped: card.dismiss() }

    Timer {
        running: false
        interval: card.n && card.n.expireTimeout > 0 ? card.n.expireTimeout : 6000
        onTriggered: Notifs.drop(card.n)
    }
    HoverHandler { id: hold }

    NumberAnimation on opacity { from: 0; to: 1; duration: Theme.surfaceDuration }
}
