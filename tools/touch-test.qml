// SPDX-License-Identifier: MIT
// Full-screen touch test: draws every finger's path and logs downs and ups.
// usage, in the Plasma session, once per screen: qml6 touch-test.qml -- DSI-1
import QtQuick
import QtQuick.Window

Window {
    id: win
    property string out: Qt.application.arguments[Qt.application.arguments.length - 1]
    property var colors: ["#e74c3c", "#2ecc71", "#3498db", "#f1c40f", "#9b59b6",
                          "#e67e22", "#1abc9c", "#ecf0f1", "#ff69b4", "#7f8c8d"]
    property var last: ({})
    property int downs: 0
    title: "touchtest " + out
    color: "black"
    visible: true
    visibility: Window.FullScreen

    Canvas {
        id: canvas
        anchors.fill: parent
        property var segs: []
        property bool wipe: false
        onPaint: {
            var c = getContext("2d")
            if (wipe) { c.reset(); wipe = false }
            c.lineWidth = 3
            for (var i = 0; i < segs.length; i++) {
                var s = segs[i]
                c.strokeStyle = s[0]; c.fillStyle = s[0]
                c.beginPath()
                if (s.length === 3) { c.arc(s[1], s[2], 5, 0, 6.3); c.fill() }
                else { c.moveTo(s[1], s[2]); c.lineTo(s[3], s[4]); c.stroke() }
            }
            segs = []
        }
    }
    Text { anchors.centerIn: parent; color: "#777"; font.pixelSize: 18
        horizontalAlignment: Text.AlignHCenter
        text: win.out + "\nfingers down: " + Object.keys(win.last).length + "\ntouches: " + win.downs }
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.6; width: 110; height: 44; radius: 8; color: "#333"
        Text { anchors.centerIn: parent; text: "Clear"; color: "white" } }

    MultiPointTouchArea {
        anchors.fill: parent
        maximumTouchPoints: 10
        onPressed: (pts) => {
            for (var i = 0; i < pts.length; i++) {
                var p = pts[i]
                if (Math.abs(p.x - width / 2) < 55 && p.y > height * 0.6 && p.y < height * 0.6 + 44) { canvas.wipe = true; win.downs = 0 }
                win.last[p.pointId] = [p.x, p.y]; win.downs++
                canvas.segs.push([win.colors[p.pointId % 10], p.x, p.y])
                console.log("DOWN", win.out, (p.x / width).toFixed(3), (p.y / height).toFixed(3))
            }
            win.lastChanged(); canvas.requestPaint()
        }
        onUpdated: (pts) => {
            for (var i = 0; i < pts.length; i++) {
                var p = pts[i], l = win.last[p.pointId]
                if (l) canvas.segs.push([win.colors[p.pointId % 10], l[0], l[1], p.x, p.y])
                win.last[p.pointId] = [p.x, p.y]
            }
            canvas.requestPaint()
        }
        onReleased: (pts) => { for (var i = 0; i < pts.length; i++) { console.log("UP", win.out); delete win.last[pts[i].pointId] } win.lastChanged() }
        onCanceled: (pts) => { for (var i = 0; i < pts.length; i++) { console.log("CANCEL", win.out); delete win.last[pts[i].pointId] } win.lastChanged() }
    }
}
