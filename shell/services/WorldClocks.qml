pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root
    property var values: []
    function refresh() { if (!query.running) { query.command=["python3",Qt.resolvedUrl("../scripts/world-clocks.py").toString().replace("file://",""),JSON.stringify(Preferences.calendar.zones)]; query.running=true } }
    Timer { interval: 60000; repeat: true; running: Shell.open==="calendar"; onTriggered: root.refresh() }
    Connections { target: Shell; function onOpenChanged() { if (Shell.open==="calendar") root.refresh() } }
    Connections { target: Preferences; function onValuesChanged() { if (Shell.open==="calendar") root.refresh() } }
    Process { id: query; stdout: StdioCollector { onStreamFinished: { try { root.values=JSON.parse(text) } catch (error) { root.values=[] } } } }
}
