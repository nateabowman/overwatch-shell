import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
ColumnLayout {
    id:root
    property bool controls:true
    property int station:Windows.active ? Windows.active.wsId : (Windows.stations.length ? Windows.stations[0].id : 1)
    property int selected:0
    readonly property var items:Windows.list.filter(w=>w.wsId===station)
    property string chosenAddress:items[selected] ? items[selected].address : ""
    focus:true
    Keys.onPressed:event=>{
        if(event.key===Qt.Key_Left)selected=Math.max(0,selected-1)
        else if(event.key===Qt.Key_Right)selected=Math.min(items.length-1,selected+1)
        else if(event.key===Qt.Key_Return && chosenAddress && controls){Windows.act("focus",chosenAddress);Magi.close()}
        else if(event.key>=Qt.Key_1 && event.key<=Qt.Key_9){var id=event.key-Qt.Key_0;if(event.modifiers&Qt.AltModifier && chosenAddress && controls)Windows.act("move",chosenAddress,id);else {station=id;selected=0}}
        else return
        event.accepted=true
    }
    Component.onCompleted:forceActiveFocus()
    Heading { text:root.controls ? "COMMAND CENTER" : "STATION OBSERVATION" }
    Label { text:"Arrows select · Enter focuses · Alt+1–9 moves · Drag onto a station";Layout.fillWidth:true;color:Theme.muted }
    Flow {
        Layout.fillWidth:true;spacing:6;
        Repeater {
            model:Windows.stations
            Button {
                id:stationButton;required property var modelData;text:Windows.label(modelData.id);checkedStyle:root.station===modelData.id
                onClicked:{root.station=modelData.id;root.selected=0}
                DropArea { anchors.fill:parent;keys:["application/x-magi-window"];onDropped:drop=>{if(root.controls) {Windows.act("move",drop.getDataAsString("application/x-magi-window"),stationButton.modelData.id);drop.acceptProposedAction()} } }
            }
        }
        Button { visible:root.controls;text:"Go to station";onClicked:{Windows.workspace(root.station);Magi.close()} }
    }
    Flickable {
        id:previewScroll
        Layout.fillWidth:true;Layout.fillHeight:true;clip:true;contentHeight:grid.implicitHeight
        Grid {
            id:grid;width:parent.width;columns:Math.max(1,Math.floor(width/300));spacing:12
            Repeater {
                model:root.items
                Rectangle {
                    id:card;required property var modelData;required property int index
                    width:(grid.width-(grid.columns-1)*12)/grid.columns;height:255*Theme.scale
                    color:Theme.panel;border.color:root.selected===index ? Theme.orange : Theme.line;border.width:root.selected===index ? 2 : 1
                    Drag.active:drag.active;Drag.dragType:Drag.Automatic;Drag.supportedActions:Qt.MoveAction;Drag.mimeData:({"application/x-magi-window":modelData.address})
                    DragHandler { id:drag;target:null;enabled:root.controls }
                    TapHandler { onTapped:root.selected=card.index;onDoubleTapped:if(root.controls){Windows.act("focus",card.modelData.address);Magi.close()} }
                    Column {
                        anchors { fill:parent;margins:12 }
spacing:8
                        Item {
                            width:parent.width;height:165*Theme.scale
                            Loader { anchors.fill:parent;active:!Magi.fixture && Magi.page==="overview" && !Magi.locked && card.y+card.height>previewScroll.contentY && card.y<previewScroll.contentY+previewScroll.height;source:"Preview.qml";onLoaded:{item.address=Qt.binding(()=>card.modelData.address);item.capturing=Qt.binding(()=>active)} }
                            Label { visible:Magi.fixture;anchors.centerIn:parent;text:"Preview unavailable\nIsolated fixture";color:Theme.muted }
                        }
                        Label { width:parent.width;text:card.modelData.title;maximumLineCount:1;elide:Text.ElideRight }
                        Label { width:parent.width;text:card.modelData.cls+" · "+(card.modelData.floating ? "Floating" : "Tiled");color:Theme.muted;font.pixelSize:11*Theme.scale }
                    }
                }
            }
        }
        Label { visible:!root.items.length;anchors.centerIn:parent;text:Windows.error || "No windows in this station" }
    }
    Flow {
        visible:root.controls;Layout.fillWidth:true;spacing:6;
        Button { text:"Focus";enabled:!!root.chosenAddress;onClicked:{Windows.act("focus",root.chosenAddress);Magi.close()} }
        Button { text:"Toggle floating";enabled:!!root.chosenAddress;onClicked:Windows.act("float",root.chosenAddress) }
        Button { text:"Close window";enabled:!!root.chosenAddress;onClicked:Windows.act("close",root.chosenAddress) }
    }
}
