// SPDX-License-Identifier: MIT
// Touch calibration targets for one screen. Shows nine crosshairs in turn and
// prints where each tap landed, as fractions of the screen:
//   CAL <target x> <target y> <touch x> <touch y>
// usage (in the Plasma session): qml6 touch-calibrate.qml -- [edge] <output name, e.g. DSI-1>
// "edge" puts the targets 3% from the top and bottom edges instead of the 3x3 grid.
import QtQuick
import QtQuick.Window

Window {
    id: win
    property var args: Qt.application.arguments
    property string outputName: args[args.length - 1]
    property bool edge: args.indexOf("edge") >= 0
    property var targets: edge ? [[0.1, 0.97], [0.5, 0.97], [0.9, 0.97],
                                  [0.1, 0.03], [0.5, 0.03], [0.9, 0.03]]
                               : [[0.1, 0.1], [0.5, 0.1], [0.9, 0.1],
                                  [0.1, 0.5], [0.5, 0.5], [0.9, 0.5],
                                  [0.1, 0.9], [0.5, 0.9], [0.9, 0.9]]
    property int idx: 0
    color: "black"
    visibility: Window.FullScreen
    Component.onCompleted: {
        for (var i = 0; i < Qt.application.screens.length; i++)
            if (Qt.application.screens[i].name === outputName)
                win.screen = Qt.application.screens[i]
        console.log("SCREEN", win.screen.name, win.width, win.height)
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: parent.height * 0.25
        color: "white"
        font.pixelSize: 20
        text: "Tap the centre of the cross (" + (idx + 1) + " / " + targets.length + ")"
    }

    Item {
        id: cross
        x: targets[idx][0] * win.width
        y: targets[idx][1] * win.height
        Rectangle { x: -30; y: -1; width: 60; height: 3; color: "red" }
        Rectangle { x: -1; y: -30; width: 3; height: 60; color: "red" }
        Rectangle { x: -8; y: -8; width: 16; height: 16; radius: 8; color: "transparent"; border.color: "white" }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: (m) => {
            console.log("CAL", targets[idx][0], targets[idx][1],
                        (m.x / win.width).toFixed(4), (m.y / win.height).toFixed(4))
            if (++idx >= targets.length)
                Qt.quit()
        }
    }
}
