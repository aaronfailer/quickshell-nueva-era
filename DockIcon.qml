import QtQuick
import QtQuick.Effects
import "."

// Una celda del dock: una aplicacion (agrupa todas sus ventanas). Ahora es un
// glifo verde proyectado desde el riel inferior: el haz nace abajo, en la
// barra, y se desvanece hacia el icono que queda suspendido sobre ella.
Item {
    id: root
    property var app: null
    property int cellSize: 30

    signal clicked()
    signal hoverChanged(bool active)

    width: root.cellSize
    height: root.cellSize

    readonly property bool focused: !!(app && app.focused)
    readonly property bool minimized: !!(app && app.allMinimized)
    readonly property int windowCount: (app && app.windows) ? app.windows.length : 0

    Projection {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height
        width: root.cellSize + 16
        height: 40
        beamColor: Theme.holoGreen
        intensity: root.focused ? 1 : 0.68
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: width / 2
        color: root.focused ? Theme.holoFillHover : "transparent"
        border.width: root.focused ? 2 : 1
        border.color: root.focused ? Theme.holoGreen : Theme.holoLine
        opacity: root.minimized ? Theme.opacityDisabled : 1

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    Image {
        id: ico
        anchors.centerIn: parent
        width: root.cellSize - 4
        height: root.cellSize - 4
        source: root.app && root.app.icon ? "image://icon/" + root.app.icon : ""
        sourceSize.width: root.cellSize - 4
        sourceSize.height: root.cellSize - 4
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
    }

    MultiEffect {
        source: ico
        anchors.fill: ico
        visible: ico.status === Image.Ready
        colorization: 1
        colorizationColor: Theme.holoGreen
        opacity: root.minimized ? Theme.opacityDisabled
                                : (root.focused ? 1 : Theme.opacityHigh)
    }

    // Fallback si el tema de iconos no tiene el de esta app.
    Text {
        anchors.centerIn: parent
        visible: ico.status !== Image.Ready && root.app
        text: root.app && root.app.cls ? root.app.cls.charAt(0).toUpperCase() : "?"
        font.family: Theme.fontHud
        font.pixelSize: Theme.fontSize12
        color: Theme.holoGreen
    }

    // Badge con la cantidad de ventanas; solo con mas de una.
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: -3
        anchors.right: parent.right
        anchors.rightMargin: -3
        width: 12
        height: 12
        radius: width / 2
        visible: root.windowCount > 1
        color: Theme.holoBackground
        border.width: 1
        border.color: Theme.holoLine

        Text {
            anchors.centerIn: parent
            text: root.windowCount
            font.family: Theme.fontHud
            font.pixelSize: Theme.fontSize8
            font.bold: true
            color: Theme.holoGreen
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hoverChanged(true)
        onExited: root.hoverChanged(false)
        onClicked: root.clicked()
    }
}
