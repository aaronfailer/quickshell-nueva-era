import QtQuick
import QtQuick.Effects
import "."

// Semi circulo proyectado sobre el icono de su app: una ventana del grupo.
// Mantiene la numeracion por orden de apertura y el clic minimizar/restaurar.
Item {
    id: root
    property var app: null
    property var window: null
    property int number: 1
    property bool focused: false
    property bool minimized: false

    // Controlados por AppDock: burst en cono y estiramiento de gota.
    property real spread: 0
    property real stretch: 0
    property int chipSize: 24
    // Borde superior de la banda de iconos, donde nace el haz.
    property real deckY: 32

    signal clicked()
    signal hoverChanged(bool active)

    width: root.chipSize - root.stretch
    height: (root.chipSize + root.stretch) / 2

    Projection {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: root.chipSize + 14
        height: Math.max(8, root.deckY - parent.y - 2)
        beamColor: Theme.holoGreen
        intensity: root.spread
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: root.minimized ? Theme.opacityDisabled : 1

        Canvas {
            id: disc
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d")
                const w = width
                const h = height
                ctx.clearRect(0, 0, w, h)
                ctx.beginPath()
                ctx.moveTo(0, h)
                ctx.arc(w / 2, h, w / 2, Math.PI, 2 * Math.PI)
                ctx.closePath()
                ctx.fillStyle = Theme.holoBackground
                ctx.fill()
                ctx.lineWidth = root.focused ? 2 : 1
                ctx.strokeStyle = root.focused ? Theme.holoGreen : Theme.holoLine
                ctx.stroke()
            }
            Connections {
                target: root
                function onFocusedChanged() { disc.requestPaint() }
                function onWidthChanged() { disc.requestPaint() }
                function onHeightChanged() { disc.requestPaint() }
            }
            Component.onCompleted: requestPaint()
        }

        Image {
            id: ico
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            width: Math.min(12, parent.width - 4)
            height: width
            source: root.app && root.app.icon ? "image://icon/" + root.app.icon : ""
            sourceSize.width: 12
            sourceSize.height: 12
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
        }

        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            visible: ico.status !== Image.Ready && root.app
            text: root.app && root.app.cls ? root.app.cls.charAt(0).toUpperCase() : "?"
            font.family: Theme.fontHud
            font.pixelSize: Theme.fontSize8
            color: Theme.holoGreen
        }

        // Numero translucido con contorno oscuro para que se lea sobre el icono.
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 1
            text: root.number
            font.family: Theme.fontHud
            font.pixelSize: Theme.fontSize8
            font.bold: true
            color: Theme.holoGreen
            style: Text.Outline
            styleColor: Theme.holoBackground
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hoverChanged(true)
        onExited: root.hoverChanged(false)
        onClicked: root.clicked()
    }
}
