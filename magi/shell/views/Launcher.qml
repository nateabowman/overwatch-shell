import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
ColumnLayout {
    id:root
    property int selected:0
    readonly property var entries:DesktopEntries.applications.values.filter(e=>e.name.toLowerCase().includes(search.text.toLowerCase())).sort((a,b)=>{var f=Preferences.values.launcher.favorites;return Number(f.includes(b.id))-Number(f.includes(a.id)) || a.name.localeCompare(b.name)})
    function launch(index) { var e=entries[index];if (e && !Magi.fixture) { e.execute();Magi.close() } }
    Heading { text:"APPLICATION DISPATCH" }
    Label { text:"Search · ↑ / ↓ select · Enter launch · Tab reach favorites";color:Theme.muted;Layout.fillWidth:true }
    Field { id:search;Layout.fillWidth:true;placeholderText:"Search applications";focus:true;onTextChanged:root.selected=0;onAccepted:root.launch(root.selected)
        Keys.onDownPressed:root.selected=Math.min(root.entries.length-1,root.selected+1)
        Keys.onUpPressed:root.selected=Math.max(0,root.selected-1)
        Component.onCompleted:forceActiveFocus()
    }
    ListView {
        id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:6;model:root.entries;currentIndex:root.selected
        onCurrentIndexChanged:positionViewAtIndex(currentIndex,ListView.Contain)
        delegate:RowLayout {
            required property var modelData;required property int index
            width:list.width;height:48*Theme.scale
            Button { Layout.fillWidth:true;text:modelData.name;checkedStyle:index===root.selected;onClicked:root.launch(index) }
            Button { text:Preferences.values.launcher.favorites.includes(modelData.id) ? "Unfavorite" : "Favorite";onClicked:{var f=Preferences.values.launcher.favorites.slice();if(f.includes(modelData.id))f=f.filter(x=>x!==modelData.id);else f.push(modelData.id);Preferences.set("launcher","favorites",f)} }
        }
    }
    Label { visible:!root.entries.length;text:"No matching applications" }
}
