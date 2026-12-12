import QtQuick
import "."

// Agujero negro del menu principal. Cuatro capas deterministas dibujadas con
// Canvas, sin fotos ni texturas: halo exterior, disco de acrecion que gira,
// horizonte de sucesos negro y anillo de fotones en el limbo. Todos los
// colores viven en Theme.qml. La apertura es sin rebote (OutCubic) y el disco
// sigue girando mientras el horizonte se retrae.
Item {
    id: root

    property real diameter: 396
    property bool open: false

    // reveal 0 -> 1: crece desde un punto sin el OutBack del menu anterior.
    property real reveal: root.open ? 1 : 0
    Behavior on reveal {
        NumberAnimation { duration: 620; easing.type: Easing.OutCubic }
    }

    width: root.diameter
    height: root.diameter
    scale: 0.04 + 0.96 * root.reveal
    opacity: root.reveal

    // Constantes relativas al diametro: con 396 px el horizonte mide ~101 px
    // de radio, el disco va de ~109 a ~180 y el halo muere en los 198 px del
    // area del menu. Los iconos orbitan a 145 px, sobre el disco.
    readonly property real horizonRadius: root.diameter * 0.255
    readonly property real diskInner: root.diameter * 0.275
    readonly property real diskOuter: root.diameter * 0.455

    // --- Halo exterior ----------------------------------------------------
    Canvas {
        id: halo
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const c = root.diameter / 2
            const inner = root.horizonRadius
            const outer = root.diameter / 2
            const col = Theme.menuHalo
            const grad = ctx.createRadialGradient(c, c, inner, c, c, outer)
            grad.addColorStop(0.00, Qt.rgba(col.r, col.g, col.b, col.a))
            grad.addColorStop(0.35, Qt.rgba(col.r, col.g, col.b, col.a * 0.50))
            grad.addColorStop(0.70, Qt.rgba(col.r, col.g, col.b, col.a * 0.14))
            grad.addColorStop(1.00, Qt.rgba(col.r, col.g, col.b, 0))
            ctx.clearRect(0, 0, root.diameter, root.diameter)
            ctx.fillStyle = grad
            ctx.fillRect(0, 0, root.diameter, root.diameter)
        }
    }

    // --- Disco de acrecion -----------------------------------------------
    // Se dibuja una sola vez con bandas radiales y segmentos angulares: el
    // brillo decae hacia afuera y es mas fuerte del lado derecho (beaming
    // Doppler). La rotacion la hace el Item, no el Canvas, para no repintar.
    Item {
        id: diskSpin
        anchors.fill: parent

        NumberAnimation on rotation {
            from: 0
            to: 360
            duration: 18000
            loops: Animation.Infinite
            running: root.reveal > 0.02
        }

        Canvas {
            id: disk
            anchors.fill: parent

            onPaint: {
                const ctx = getContext("2d")
                const d = root.diameter
                const c = d / 2
                const inner = root.diskInner
                const outer = root.diskOuter
                const ic = Theme.menuDiskInner
                const oc = Theme.menuDiskOuter
                const bands = 14
                const segs = 150
                const bandWidth = (outer - inner) / bands + 1.2

                ctx.clearRect(0, 0, d, d)
                for (let b = 0; b < bands; b++) {
                    const t = b / (bands - 1)
                    const r = inner + (outer - inner) * t
                    const radial = 1 - 0.72 * t
                    const rr = ic.r + (oc.r - ic.r) * t
                    const gg = ic.g + (oc.g - ic.g) * t
                    const bb = ic.b + (oc.b - ic.b) * t
                    for (let i = 0; i < segs; i++) {
                        const a0 = i * 2 * Math.PI / segs
                        const a1 = (i + 1) * 2 * Math.PI / segs + 0.012
                        const beam = 0.20 + 0.80
                            * Math.pow((1 + Math.cos(a0)) / 2, 2.2)
                        ctx.beginPath()
                        ctx.arc(c, c, r, a0, a1)
                        ctx.lineWidth = bandWidth
                        ctx.strokeStyle = Qt.rgba(rr, gg, bb, 0.10 * radial * beam)
                        ctx.stroke()
                    }
                }
            }
        }
    }

    // --- Horizonte de sucesos ---------------------------------------------
    Rectangle {
        anchors.centerIn: parent
        width: root.horizonRadius * 2
        height: width
        radius: width / 2
        color: Theme.menuHorizon
    }

    // --- Anillo de fotones ------------------------------------------------
    // Un bloom ancho y muy tenue mas un trazo fino y brillante en el limbo.
    Canvas {
        id: photonRing
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const c = root.diameter / 2
            const r = root.horizonRadius
            const col = Theme.menuPhoton
            ctx.clearRect(0, 0, root.diameter, root.diameter)

            ctx.beginPath()
            ctx.arc(c, c, r, 0, 2 * Math.PI)
            ctx.lineWidth = 9
            ctx.strokeStyle = Qt.rgba(col.r, col.g, col.b, col.a * 0.16)
            ctx.stroke()

            ctx.beginPath()
            ctx.arc(c, c, r, 0, 2 * Math.PI)
            ctx.lineWidth = 2
            ctx.strokeStyle = Qt.rgba(col.r, col.g, col.b, col.a)
            ctx.stroke()
        }
    }

    onDiameterChanged: {
        halo.requestPaint()
        disk.requestPaint()
        photonRing.requestPaint()
    }

    Component.onCompleted: {
        halo.requestPaint()
        disk.requestPaint()
        photonRing.requestPaint()
    }
}
