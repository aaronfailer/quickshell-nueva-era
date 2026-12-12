import QtQuick
import "."

// Barra de telemetria del panel holografico. Muestra el valor con umbrales
// (verde / ambar / rojo), marcas segmentadas y tooltip al pasar el mouse.
Item {
    id: root

    property string label: ""
    property real value: 0
    property string detail: ""
    property color barColor: Theme.holoGreen
    property color warnColor: Theme.holoAmber
    property color alertColor: Theme.holoRed
    property bool barHovered: false

    width: 186
    height: 30

    readonly property real pct: Math.max(0, Math.min(1, root.value))
    readonly property color activeColor: root.pct > 0.86 ? root.alertColor
        : (root.pct > 0.66 ? root.warnColor : root.barColor)

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.label
        font.family: Theme.fontHud
        font.pixelSize: 9
        font.bold: true
        color: root.barHovered ? Theme.holoGreen : Theme.holoDim
    }

    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: Math.round(root.pct * 100) + "%"
        font.family: Theme.fontHud
        font.pixelSize: 9
        color: root.activeColor
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 14
        height: 9
        color: Theme.holoFill
        border.width: 1
        border.color: Theme.holoLine

        Rectangle {
            anchors.left: parent.left
            anchors.leftMargin: 1
            anchors.top: parent.top
            anchors.topMargin: 1
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            width: (parent.width - 2) * root.pct
            color: root.activeColor
            opacity: 0.82

            Behavior on width {
                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
            }
        }

        Repeater {
            model: 9
            Rectangle {
                x: (parent.width / 10) * (index + 1)
                y: 0
                width: 1
                height: parent.height
                color: Theme.holoLine
                opacity: 0.7
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.barHovered = true
        onExited: root.barHovered = false
    }

    Rectangle {
        visible: root.barHovered
        z: 10
        anchors.left: parent.left
        anchors.bottom: parent.top
        anchors.bottomMargin: 2
        width: 170
        height: 22
        radius: 3
        color: Theme.holoBackground
        border.width: 1
        border.color: Theme.holoLine
        Text {
            anchors.centerIn: parent
            text: root.label + "  " + Math.round(root.pct * 100)
                  + "%  " + root.detail
            font.family: Theme.fontHud
            font.pixelSize: 8
            color: Theme.holoGreen
        }
    }
}
