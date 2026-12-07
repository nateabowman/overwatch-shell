import QtQuick
Item {
    id:root
    property color ink:Theme.orange
    property string title:"MAGI"
    Canvas {
        anchors.fill:parent
        onPaint:{ var c=getContext('2d');c.reset();c.strokeStyle=root.ink;c.lineWidth=1.5;var w=width,h=height;
            c.beginPath();c.moveTo(w*.2,h*.05);c.lineTo(w*.8,h*.05);c.lineTo(w*.98,h*.5);c.lineTo(w*.8,h*.95);c.lineTo(w*.2,h*.95);c.lineTo(w*.02,h*.5);c.closePath();c.stroke();
            c.beginPath();c.moveTo(w*.5,h*.1);c.lineTo(w*.5,h*.48);c.lineTo(w*.15,h*.78);c.moveTo(w*.5,h*.48);c.lineTo(w*.85,h*.78);c.stroke(); }
    }
    Heading { anchors.centerIn:parent;text:root.title;font.pixelSize:Math.min(parent.width/5,36);color:root.ink }
}
