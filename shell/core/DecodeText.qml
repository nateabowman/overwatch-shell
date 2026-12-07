import QtQuick
import qs.core
import qs.services

// Decorative copy only. Accessible text always exposes the complete heading.
Text {
    id: root
    property string target: ""
    property int stepMs: 22
    property int charsPerStep: 2
    property bool decorative: false
    property int revealed: 0
    property string rendered: ""
    readonly property bool animate: decorative && Effects.enabled("decode") && visible
    text: animate ? rendered : target
    Accessible.name: target
    textFormat: Text.PlainText
    color: Theme.text
    font.family: Theme.mono
    font.pixelSize: Theme.secondarySize
    function restart() {
        tick.stop()
        revealed=0
        rendered=target
        if (animate && target.length) { render(); tick.start() }
    }
    function render() {
        var glyphs="#/<>[]{}=+-_|:;01XKZV", tail=""
        for (var i=revealed;i<Math.min(target.length,revealed+6);i++) tail+=target[i]===" " ? " " : glyphs[Math.floor(Math.random()*glyphs.length)]
        rendered=target.slice(0,revealed)+tail
    }
    onTargetChanged: restart()
    onAnimateChanged: restart()
    Component.onCompleted: restart()
    Timer {
        id: tick; interval: Math.max(10,root.stepMs); repeat: true
        onTriggered: {
            // Finish even long headings within roughly half a second.
            root.revealed=Math.min(root.target.length,root.revealed+Math.max(1,root.charsPerStep,Math.ceil(root.target.length/24)))
            root.render()
            if (root.revealed>=root.target.length) stop()
        }
    }
}
