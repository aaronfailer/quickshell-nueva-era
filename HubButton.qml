import QtQuick
import QtQuick.Effects
import "."

// Boton meteorito de la orbita del Sol: una silueta irregular de 8 vertices
// con esquinas suavizadas, contorno blanco y relleno oscuro sutil para que el
// glifo y la etiqueta se lean sobre el wallpaper. El LED se enciende mientras
// su panel esta abierto.
Item {
    id: root
    property string glyph: "●"
    property string label: ""
    property bool active: false
    // "current" marca la recamara que el tambor tiene de frente; "active"
    // sigue significando que su panel circular esta abierto.
    property bool current: false
    property color glyphColor: Theme.iconWidget
    property bool alert: false
    property color alertColor: Theme.accentRed
    property string tipFont: Theme.fontIcons

    signal clicked()

    width: 30
    height: 30

    Canvas {
        id: stone
        anchors.fill: parent

        property color fillColor: (root.active || root.current)
            ? Theme.meteorFillActive
            : (mouse.containsMouse ? Theme.meteorFillHover : Theme.meteorFill)
        property color strokeColor: (root.active || root.current)
            ? Theme.glassBorderActive : Theme.glassBorderSoft

        scale: (root.active || root.current) ? 1.10 : 1.0

        onPaint: {
            const ctx = getContext("2d")
            const w = root.width
            const h = root.height

            // Vertices normalizados con radios muy dispares (0.26..0.48) y dos
            // concavidades. Los puntos medios con quadraticCurveTo daban un
            // circulo casi perfecto: aca se dibuja con lineTo para que se lea
            // como una piedra con facetas.
            const raw = [
                [0.45, 0.20], [0.78, 0.11], [0.91, 0.43], [0.72, 0.63],
                [0.73, 0.90], [0.40, 0.78], [0.09, 0.74], [0.18, 0.44],
                [0.21, 0.16]
            ]
            const p = raw.map(function(v) { return [v[0] * w, v[1] * h] })

            ctx.clearRect(0, 0, w, h)
            ctx.beginPath()
            ctx.moveTo(p[0][0], p[0][1])
            for (let i = 1; i < p.length; i++)
                ctx.lineTo(p[i][0], p[i][1])
            ctx.closePath()

            ctx.fillStyle = fillColor
            ctx.fill()
            ctx.lineJoin = "round"
            ctx.lineWidth = (root.active || root.current)
                ? Theme.glassBorderWidth : Theme.glassHairlineWidth
            ctx.strokeStyle = strokeColor
            ctx.stroke()
        }

        onFillColorChanged: stone.requestPaint()
        onStrokeColorChanged: stone.requestPaint()

        Behavior on scale {
            NumberAnimation { duration: 200; easing.type: Easing.OutBack }
        }
        Behavior on fillColor { ColorAnimation { duration: 160 } }
        Behavior on strokeColor { ColorAnimation { duration: 160 } }
    }

    MultiEffect {
        source: stone
        anchors.fill: stone
        visible: root.active || root.current
        brightness: 0.12
        blurEnabled: true
        blur: 0.35
        blurMax: 16
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        text: root.glyph
        font.family: root.tipFont
        font.pixelSize: 13
        color: root.active ? Theme.textPrimary : root.glyphColor
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 1
        text: root.label
        font.family: Theme.fontData
        font.pixelSize: 6
        color: (root.active || root.current) ? Theme.textPrimary : Theme.textDim
    }

    // Indicador LED: encendido con el panel abierto, apagado en caso contrario.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: 4
        height: 4
        radius: 2
        color: root.active ? Theme.accentGreen
                           : (root.current ? Theme.accentBlueBright : Qt.rgba(1, 1, 1, 0.14))
        opacity: root.active || root.current ? 1 : 0.7
    }

    Rectangle {
        visible: root.alert && !root.active
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.rightMargin: 1
        width: 7
        height: 7
        radius: 3.5
        color: root.alertColor
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.5)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    onActiveChanged: stone.requestPaint()
    onCurrentChanged: stone.requestPaint()
    Component.onCompleted: stone.requestPaint()
}
