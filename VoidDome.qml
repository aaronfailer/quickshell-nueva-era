import QtQuick
import "."

// Campana de cristal de una sola pieza que envuelve al agujero negro del
// VoidButton. Mide 64 px de diametro y su centro coincide con el del agujero
// (x=44, y=0 dentro de la ventana de 88x64). Como la ventana empieza en
// Theme.topClockBottom,
// solo se ve la mitad inferior: igual que el agujero que contiene, el reloj
// oculta la otra. Al abrirse, el semicirculo gira 180 grados sobre su centro
// hacia la derecha y se oculta del todo, dejando el hueco libre para que salga
// el agujero. El giro lo maneja el dueno via `open` (`domeOpen`); no tiene
// animacion ni timers propios
// y tampoco MouseArea, asi que no roba hover ni clics.
Item {
    id: root

    property real open: 0

    readonly property int domeRadius: 32
    readonly property color glassFill: Qt.rgba(
        Theme.glassFillSoft.r, Theme.glassFillSoft.g,
        Theme.glassFillSoft.b, 0.35)
    readonly property color glassEdge: Qt.rgba(
        Theme.glassBorder.r, Theme.glassBorder.g,
        Theme.glassBorder.b, 0.55)
    readonly property color glassShine: Qt.rgba(
        Theme.glassBorderActive.r, Theme.glassBorderActive.g,
        Theme.glassBorderActive.b, 0.55)

    width: root.domeRadius * 2
    height: root.domeRadius + 2

    Canvas {
        id: shell
        anchors.fill: parent

        antialiasing: true
        // Pivote en el centro del circulo (borde superior del item): al girar,
        // la media luna se desplaza a un lado sin cambiar de centro.
        transformOrigin: Item.Top
        rotation: -root.open * 180

        onPaint: {
            const ctx = getContext("2d")
            const r = root.domeRadius
            const cx = r
            ctx.clearRect(0, 0, width, height)

            // Casco inferior con relleno tenue, cerrado sobre el diametro (el
            // reloj tapa esa recta, asi que no se ve ningun borde artificial).
            ctx.beginPath()
            ctx.moveTo(cx + r, 0)
            ctx.arc(cx, 0, r, 0, Math.PI, false)
            ctx.closePath()
            ctx.fillStyle = root.glassFill
            ctx.fill()

            // Borde exterior del vidrio.
            ctx.beginPath()
            ctx.arc(cx, 0, r, 0, Math.PI, false)
            ctx.lineWidth = Theme.glassBorderWidth
            ctx.strokeStyle = root.glassEdge
            ctx.stroke()

            // Doble pared interior, apenas insinuada.
            ctx.beginPath()
            ctx.arc(cx, 0, r - 3, 0, Math.PI, false)
            ctx.lineWidth = Theme.glassHairlineWidth
            ctx.strokeStyle = Theme.glassInnerLine
            ctx.stroke()

            // Reflejos cortos en ambos lados del casco.
            ctx.beginPath()
            ctx.arc(cx, 0, r - 1, 0.48, 0.92, false)
            ctx.lineWidth = Theme.glassBorderWidth
            ctx.strokeStyle = root.glassShine
            ctx.stroke()

            ctx.beginPath()
            ctx.arc(cx, 0, r - 1, 2.22, 2.66, false)
            ctx.lineWidth = Theme.glassBorderWidth
            ctx.strokeStyle = root.glassShine
            ctx.stroke()
        }

        Component.onCompleted: shell.requestPaint()
    }
}
