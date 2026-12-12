import QtQuick
import "."

// Iluminacion difusa de los minicirculos del dock. No es un cono: no hay
// paredes laterales ni path poligonal. Es un resplandor que nace en la
// pantalla del deck (abajo), es mas potente en el origen y se desvanece de
// forma continua hacia el circulo. La intensidad la maneja el dueno (spread
// en los chips, swappedOut en la bandeja) para que aparezca y se retraiga con
// la animacion existente. No tiene MouseArea: no captura clics.
Item {
    id: root

    property real intensity: 1
    property int beamWidth: 34
    property color beamColor: Theme.hudGreenDim

    width: root.beamWidth
    height: 28

    Canvas {
        id: glow
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const w = root.width
            const h = root.height
            const col = root.beamColor
            const a = Math.max(0, Math.min(1, root.intensity))
            ctx.clearRect(0, 0, w, h)
            if (a <= 0.001) return

            const rgba = function(alpha) {
                return Qt.rgba(col.r, col.g, col.b, col.a * alpha)
            }

            // Columna de luz: degradado radial desde la base, sin bordes.
            const radius = Math.max(h, w * 0.65)
            const grad = ctx.createRadialGradient(w / 2, h, 1, w / 2, h, radius)
            grad.addColorStop(0.00, rgba(0.52 * a))
            grad.addColorStop(0.35, rgba(0.20 * a))
            grad.addColorStop(0.70, rgba(0.05 * a))
            grad.addColorStop(1.00, rgba(0))
            ctx.fillStyle = grad
            ctx.fillRect(0, 0, w, h)

            // Charco de luz en el origen, aun mas difuso.
            const pool = ctx.createRadialGradient(
                w / 2, h, 1, w / 2, h, w / 2)
            pool.addColorStop(0, rgba(0.35 * a))
            pool.addColorStop(1, rgba(0))
            ctx.fillStyle = pool
            ctx.fillRect(0, Math.max(0, h - 12), w, 12)
        }
    }

    onIntensityChanged: glow.requestPaint()
    onBeamWidthChanged: glow.requestPaint()
    onBeamColorChanged: glow.requestPaint()
    Component.onCompleted: glow.requestPaint()
}
