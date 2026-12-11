// SPDX-License-Identifier: MIT
// Touch trail for one screen: draws a line wherever touch registers and logs
//   TRAIL <x> <y>   (fractions of the screen; one line per move)
// and a frame 2% in from every edge for reference. Closes after 60 s.
// usage (in the Plasma session): qml6 touch-trail.qml -- <output name, e.g. DSI-1>
import QtQuick
import QtQuick.Window

Window {
    id: win
    property var args: Qt.application.arguments
    property string outputName: args[args.length - 1]
    property var pts: []
    color: "black"
    visibility: Window.FullScreen
    Component.onCompleted: {
        for (var i = 0; i < Qt.application.screens.length; i++)
            if (Qt.application.screens[i].name === outputName)
                win.screen = Qt.application.screens[i]
    }
    Timer { interval: 60000; running: true; onTriggered: Qt.quit() }

    Rectangle {   // reference frame 2% in from each edge
        x: win.width * 0.02; y: win.height * 0.02
        width: win.width * 0.96; height: win.height * 0.96
        color: "transparent"; border.color: "#404040"
    }
    Text {
        anchors.centerIn: parent
        color: "white"; font.pixelSize: 18
        text: "Drag anywhere: the trail shows where touch registers"
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            var c = getContext("2d")
            c.strokeStyle = "lime"; c.lineWidth = 3
            for (var i = 1; i < pts.length; i++) {
                if (pts[i].start) continue
                c.beginPath()
                c.moveTo(pts[i - 1].x, pts[i - 1].y)
                c.lineTo(pts[i].x, pts[i].y)
                c.stroke()
            }
            if (pts.length) {
                var p = pts[pts.length - 1]
                c.fillStyle = "red"
                c.fillRect(p.x - 6, p.y - 6, 12, 12)
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        function add(m, start) {
            pts.push({ x: m.x, y: m.y, start: start })
            console.log("TRAIL", (m.x / win.width).toFixed(4), (m.y / win.height).toFixed(4))
            canvas.requestPaint()
        }
        onPressed: (m) => add(m, true)
        onPositionChanged: (m) => add(m, false)
        onReleased: (m) => console.log("TRAIL-UP", (m.x / win.width).toFixed(4), (m.y / win.height).toFixed(4))
    }
}
