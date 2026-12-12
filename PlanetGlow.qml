import QtQuick
import "."

// Resplandor suave alrededor de un planeta. Es un Canvas determinista: un
// degradado radial que nace EN el limbo y se debilita sin interrupciones hasta
// desaparecer justo en el borde exterior (que coincide con el borde de la
// mascara). No hay pico ni anillo: es luz que pierde intensidad con la
// distancia, con una caida tipo (1-t)^2. El color sale de Theme.qml.
//
// Detras del planeta se ve como halo exterior; delante, como brillo en el
// limbo (util en la gota, donde el planeta tapa la parte interior).
Item {
    id: root

    property real diameter: 52
    property real spread: 18
    property color glowColor: "white"

    width: root.diameter + root.spread * 2
    height: width

    Canvas {
        id: glowSurface
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const c = root.width / 2
            const inner = root.diameter / 2
            const col = root.glowColor
            const grad = ctx.createRadialGradient(c, c, inner, c, c, c)
            grad.addColorStop(0.00, Qt.rgba(col.r, col.g, col.b, col.a))
            grad.addColorStop(0.25, Qt.rgba(col.r, col.g, col.b, col.a * 0.56))
            grad.addColorStop(0.50, Qt.rgba(col.r, col.g, col.b, col.a * 0.25))
            grad.addColorStop(0.75, Qt.rgba(col.r, col.g, col.b, col.a * 0.06))
            grad.addColorStop(1.00, Qt.rgba(col.r, col.g, col.b, 0))
            ctx.clearRect(0, 0, root.width, root.height)
            ctx.fillStyle = grad
            ctx.fillRect(0, 0, root.width, root.height)
        }
    }

    onDiameterChanged: glowSurface.requestPaint()
    onSpreadChanged: glowSurface.requestPaint()
    onGlowColorChanged: glowSurface.requestPaint()
    Component.onCompleted: glowSurface.requestPaint()
}
