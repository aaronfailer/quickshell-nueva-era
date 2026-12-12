import QtQuick
import "."

// Cuerpo planetario dibujado una sola vez con Canvas. No usa imagenes ni
// azar por frame: todos los rasgos estan en coordenadas normalizadas (0..1)
// y se escalan al diametro. Los colores viven en Theme.qml.
Item {
    id: root

    property string planet: "sun"
    property real diameter: 360

    width: root.diameter
    height: root.diameter

    Canvas {
        id: surface
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const size = root.width
            const c = size / 2
            const P = function(v) { return v * size }
            ctx.clearRect(0, 0, size, size)

            ctx.save()
            ctx.beginPath()
            ctx.arc(c, c, c, 0, Math.PI * 2)
            ctx.clip()

            if (root.planet === "sun") {
                const core = ctx.createRadialGradient(
                    P(0.36), P(0.32), P(0.02), c, c, c)
                core.addColorStop(0.0, Theme.sunCore)
                core.addColorStop(0.50, Theme.sunMid)
                core.addColorStop(1.0, Theme.sunEdge)
                ctx.fillStyle = core
                ctx.fillRect(0, 0, size, size)

                function grain(x, y, r) {
                    ctx.save()
                    ctx.translate(P(x), P(y))
                    ctx.scale(P(r), P(r * 0.82))
                    ctx.beginPath()
                    ctx.arc(0, 0, 1, 0, Math.PI * 2)
                    ctx.fillStyle = Theme.sunGranule
                    ctx.fill()
                    ctx.restore()
                }

                function spot(x, y, r) {
                    ctx.save()
                    ctx.translate(P(x), P(y))
                    ctx.scale(P(r), P(r * 0.78))
                    ctx.beginPath()
                    ctx.arc(0, 0, 1, 0, Math.PI * 2)
                    ctx.fillStyle = Theme.sunSpot
                    ctx.fill()
                    ctx.restore()
                }

                // Granulacion fija: da textura sin ruido aleatorio por frame.
                grain(0.56, 0.58, 0.035)
                grain(0.64, 0.62, 0.028)
                grain(0.72, 0.56, 0.030)
                grain(0.80, 0.64, 0.026)
                grain(0.88, 0.58, 0.030)
                grain(0.54, 0.72, 0.030)
                grain(0.62, 0.78, 0.034)
                grain(0.70, 0.72, 0.026)
                grain(0.78, 0.80, 0.030)
                grain(0.86, 0.74, 0.028)
                grain(0.58, 0.90, 0.028)
                grain(0.68, 0.94, 0.030)
                grain(0.78, 0.92, 0.026)
                grain(0.90, 0.88, 0.030)
                grain(0.52, 0.52, 0.022)
                grain(0.94, 0.66, 0.022)

                spot(0.74, 0.68, 0.045)
                spot(0.86, 0.82, 0.032)
                spot(0.60, 0.84, 0.026)

                // El Sol emite luz: no lleva terminador nocturno, solo un
                // oscurecimiento suave del limbo para dar esferismo.
                const limb = ctx.createRadialGradient(c, c, c * 0.68, c, c, c)
                limb.addColorStop(0.0, Qt.rgba(1, 1, 1, 0))
                limb.addColorStop(1.0, Theme.sunLimb)
                ctx.fillStyle = limb
                ctx.fillRect(0, 0, size, size)
            } else {
                const rock = ctx.createRadialGradient(
                    P(0.34), P(0.30), P(0.03), c, c, c)
                rock.addColorStop(0.0, Theme.moonLight)
                rock.addColorStop(0.55, Theme.moonBase)
                rock.addColorStop(1.0, Theme.moonMaria)
                ctx.fillStyle = rock
                ctx.fillRect(0, 0, size, size)

                function maria(x, y, rx, ry) {
                    ctx.save()
                    ctx.translate(P(x), P(y))
                    ctx.scale(P(rx), P(ry))
                    ctx.beginPath()
                    ctx.arc(0, 0, 1, 0, Math.PI * 2)
                    ctx.fillStyle = Theme.moonMaria
                    ctx.globalAlpha = 0.55
                    ctx.fill()
                    ctx.restore()
                }

                maria(0.34, 0.62, 0.20, 0.15)
                maria(0.62, 0.40, 0.16, 0.12)
                maria(0.70, 0.74, 0.22, 0.17)
                maria(0.46, 0.86, 0.17, 0.11)

                const craters = [
                    [0.28,0.36,0.055], [0.42,0.30,0.035], [0.58,0.52,0.045],
                    [0.32,0.70,0.060], [0.50,0.66,0.030], [0.66,0.62,0.055],
                    [0.80,0.48,0.035], [0.78,0.84,0.050], [0.56,0.90,0.040],
                    [0.24,0.88,0.030], [0.88,0.68,0.028], [0.44,0.50,0.022]
                ]
                for (let i = 0; i < craters.length; i++) {
                    const it = craters[i]
                    ctx.beginPath()
                    ctx.arc(P(it[0]), P(it[1]), P(it[2]), 0, Math.PI * 2)
                    ctx.fillStyle = Theme.moonCrater
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(P(it[0] - it[2] * 0.18), P(it[1] - it[2] * 0.18),
                            P(it[2] * 0.82), 3.5, 5.8)
                    ctx.strokeStyle = Theme.moonCraterRim
                    ctx.lineWidth = Math.max(0.6, size * 0.004)
                    ctx.stroke()
                }

                const shade = ctx.createRadialGradient(
                    P(0.32), P(0.28), P(0.25), P(0.74), P(0.80), P(1.0))
                shade.addColorStop(0.0, Theme.moonShadeClear)
                shade.addColorStop(1.0, Theme.moonShade)
                ctx.fillStyle = shade
                ctx.fillRect(0, 0, size, size)
            }

            ctx.restore()

            const rimColor = root.planet === "sun"
                ? Theme.sunCorona : Theme.moonAtmosphere
            ctx.beginPath()
            ctx.arc(c, c, c - 1, 0, Math.PI * 2)
            ctx.strokeStyle = rimColor
            ctx.lineWidth = Math.max(1, size * 0.008)
            ctx.stroke()
        }
    }

    onPlanetChanged: surface.requestPaint()
    onDiameterChanged: surface.requestPaint()
    Component.onCompleted: surface.requestPaint()
}
