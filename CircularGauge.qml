import QtQuick

// Medidor circular relleno, usado por el panel de estadisticas.
Item {
    id: root
    property real value: 0
    property color barColor: Theme.accent
    property string caption: ""
    property string detail: ""

    width: 68
    height: 82

    Canvas {
        id: canvas
        anchors.horizontalCenter: parent.horizontalCenter
        width: 68
        height: 68
        onPaint: {
            const ctx = getContext("2d")
            const cx = width / 2, cy = height / 2, r = 26
            ctx.clearRect(0, 0, width, height)
            ctx.lineWidth = 6
            ctx.lineCap = "round"

            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.10)
            ctx.beginPath()
            ctx.arc(cx, cy, r, -Math.PI / 2, Math.PI * 1.5)
            ctx.stroke()

            ctx.strokeStyle = root.barColor
            ctx.beginPath()
            ctx.arc(cx, cy, r, -Math.PI / 2,
                -Math.PI / 2 + Math.PI * 2 * Math.max(0.001, Math.min(1, root.value)))
            ctx.stroke()
        }
        Connections {
            target: root
            function onValueChanged() { canvas.requestPaint() }
            function onBarColorChanged() { canvas.requestPaint() }
        }
        Component.onCompleted: requestPaint()
    }

    Text {
        anchors.centerIn: canvas
        text: Math.round(root.value * 100) + "%"
        font.family: Theme.fontDisplay
        font.pixelSize: 13
        color: Theme.textPrimary
    }

    Text {
        anchors.top: canvas.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.caption
        font.family: Theme.fontData
        font.pixelSize: 10
        color: Theme.textSecondary
    }

    Text {
        anchors.top: canvas.bottom
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.detail
        font.family: Theme.fontData
        font.pixelSize: 7
        color: Theme.textDim
    }
}
