import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Reloj en el CENTRO SUPERIOR de la pantalla. La ventana crecio para alojar
// un marco de acero de panel de nave (174x68), pero la PANTALLA conserva
// su forma original: media capsula horizontal de 150x44 con el mismo arco
// inferior de siempre. El visor baja con Theme.topClockScreenY para que el
// marco se vea tambien por encima; su forma, tamano y contenido no cambian.
// No recibe clics.
PanelWindow {
    id: root

    // Superficie ancha para que el riel sea parte del marco. El marco es la
    // misma forma del visor expandida bezelMargin px, asi que crece con el.
    readonly property int panelWidth: Theme.topBarWidth
    readonly property int railHeight: Theme.topRailHeight
    readonly property int instrumentHeight: Theme.topInstrumentHeight
    readonly property int bezelMargin: 12
    readonly property int screenW: Theme.topClockWidth
    readonly property int screenH: 44
    readonly property int screenR: 44
    readonly property int frameWidth: root.screenW + root.bezelMargin * 2
    readonly property int frameX: Math.floor((panelWidth - frameWidth) / 2)
    // El visor baja con Theme.topClockScreenY; el marco lo envuelve con
    // bezelMargin px por arriba, lados y abajo. Toda la altura sale de
    // Theme.topClockBottom (screenY + screenH + bezelMargin).
    readonly property int screenX: root.frameX + root.bezelMargin
    readonly property int screenY: Theme.topClockScreenY
    readonly property int screenRise: Theme.topClockScreenRise
    readonly property int screenTop: root.screenY - root.screenRise
    readonly property int panelHeight: root.screenY + root.screenH
        + root.bezelMargin

    readonly property int screenWGlobal: root.screen ? root.screen.width : 1920
    readonly property int panelX: Math.max(4, Math.floor(
        (root.screenWGlobal - root.panelWidth) / 2))

    property var now: new Date()

    // Toda la barra de 640 px es zona de hover/click. Las flechas aparecen
    // sobre el visor y abren el panel proyectado desde aca abajo.
    property bool barHovered: false
    readonly property bool holoActive: HoloBridge.open

    readonly property var weekdays: ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]
    readonly property var months: ["ene", "feb", "mar", "abr", "may", "jun",
        "jul", "ago", "sep", "oct", "nov", "dic"]
    readonly property var hudWeekdays: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]

    anchors.left: true
    anchors.top: true
    margins.left: root.panelX
    margins.top: 0
    implicitWidth: root.panelWidth
    implicitHeight: root.panelHeight

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-top-clock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Superficie completa: el riel y la franja del reloj capturan hover/click
    // para disparar el panel. keyboardFocus sigue en None: nunca roba foco.
    mask: Region {
        x: 0
        y: 0
        width: root.panelWidth
        height: root.panelHeight
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // Resplandor rojo pulsante detras del marco. Solo se ve en estado critico;
    // no change ni la mascara ni la geometria de la ventana.
    Canvas {
        id: halo
        anchors.fill: parent
        z: -1
        opacity: CriticalState.level * (CriticalState.pulse ? 1 : 0.4)

        onPaint: {
            const ctx = getContext("2d")
            const cx = width / 2
            const cy = (root.screenTop + root.screenY + root.screenH) / 2
            const c = CriticalState.alertColor
            ctx.clearRect(0, 0, width, height)
            const g = ctx.createRadialGradient(cx, cy, 8, cx, cy, 108)
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.30))
            g.addColorStop(0.6, Qt.rgba(c.r, c.g, c.b, 0.10))
            g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
            ctx.fillStyle = g
            ctx.fillRect(0, 0, width, height)
        }
        Component.onCompleted: requestPaint()
    }

    Canvas {
        id: face
        anchors.fill: parent

        Connections {
            target: CriticalState
            function onLevelChanged() { face.requestPaint() }
            function onPulseChanged() { face.requestPaint() }
            function onLedStepChanged() { face.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = root.panelWidth
            const h = root.panelHeight
            const fx = root.frameX
            const fw = root.frameWidth
            const railH = root.railHeight
            const instrH = root.instrumentHeight
            const sx = root.screenX
            const sy = root.screenY
            const sw = root.screenW
            const sh = root.screenH
            const sr = root.screenR
            const rout = sr + root.bezelMargin
            const body = Theme.bezelBody
            const edge = Theme.bezelEdge
            const hi = Theme.bezelHighlight
            const gasket = Theme.bezelGasket
            const shCol = Theme.bezelShadow
            const bg = Theme.hudBackground
            ctx.clearRect(0, 0, w, h)

            const rgba = function(c, alpha) {
                return Qt.rgba(c.r, c.g, c.b,
                    c.a * (alpha === undefined ? 1 : alpha))
            }

            // Mezcla cualquier color del panel con el color de la alerta segun
            // su nivel. Con level=0 devuelve el color original, sin cambios.
            const crit = function(c, alpha) {
                const t = CriticalState.level
                const alert = CriticalState.alertColor
                return Qt.rgba(
                    c.r + (alert.r - c.r) * t,
                    c.g + (alert.g - c.g) * t,
                    c.b + (alert.b - c.b) * t,
                    c.a * (alpha === undefined ? 1 : alpha))
            }

            // Marco: la MISMA forma del visor expandida bezelMargin px. Los
            // centros de arco son los del visor, con radio sr + margen, asi
            // que el acero mide lo mismo en todo el contorno y sigue su curva.
            const bezelPath = function() {
                const x0 = fx
                const x1 = fx + fw
                ctx.beginPath()
                ctx.moveTo(x0, sy - root.bezelMargin)
                ctx.lineTo(x1, sy - root.bezelMargin)
                ctx.lineTo(x1, sy)
                ctx.arc(x1 - rout, sy, rout, 0, Math.PI / 2)
                ctx.lineTo(x0 + rout, sy + rout)
                ctx.arc(x0 + rout, sy, rout, Math.PI / 2, Math.PI)
                ctx.closePath()
            }

            // Riel superior: la franja instrumental de 7 px conserva sus
            // terminales biselados y debajo crece una banda metalica con
            // esquinas redondas. Sigue siendo UNA sola silueta: el unico
            // borde gris se dibuja sobre este path con destination-over.
            const railPath = function() {
                const tipR = 2
                const drop = tipR + (instrH - tipR * 2)
                const cornerR = 6
                ctx.beginPath()
                ctx.moveTo(tipR, 0)
                ctx.lineTo(w - tipR, 0)
                ctx.arc(w - tipR, tipR, tipR,
                    -Math.PI / 2, Math.PI / 2, false)
                ctx.lineTo(w - drop, instrH)
                ctx.lineTo(w - cornerR, instrH)
                ctx.lineTo(w - cornerR, railH - cornerR)
                ctx.arc(w - cornerR * 2, railH - cornerR, cornerR,
                    0, Math.PI / 2, false)
                ctx.lineTo(cornerR * 2, railH)
                ctx.arc(cornerR * 2, railH - cornerR, cornerR,
                    Math.PI / 2, Math.PI, false)
                ctx.lineTo(cornerR, instrH)
                ctx.lineTo(drop, instrH)
                ctx.lineTo(tipR, tipR * 2)
                ctx.arc(tipR, tipR, tipR,
                    Math.PI / 2, -Math.PI / 2, false)
                ctx.closePath()
            }

            // Bus luminoso sobre el riel: acero azul, canal oscuro, trazo
            // cian segmentado, modulos repetidos, chevrones al reloj y
            // bandas de aviso ambar en los extremos. Debajo, banda metalica
            // maciza donde se incrustan los seis botones. Todo recortado al
            // riel: no se crea ningun borde nuevo.
            const railDetails = function() {
                ctx.save()
                railPath()
                ctx.clip()

                // Banda inferior del mismo acero del marco, separada del bus
                // por una junta oscura. Sin rieles, LEDs ni scanline.
                const metal = ctx.createLinearGradient(0, instrH, 0, railH)
                metal.addColorStop(0, rgba(Theme.panelSteelHi, 0.92))
                metal.addColorStop(0.46, rgba(Theme.bezelBody, 0.94))
                metal.addColorStop(1, rgba(Theme.panelSteelLo, 1))
                ctx.fillStyle = metal
                ctx.fillRect(0, instrH, w, railH - instrH)
                ctx.fillStyle = rgba(Theme.bezelGasket, 0.9)
                ctx.fillRect(0, instrH, w, 1)
                ctx.fillStyle = rgba(Theme.bezelHighlight, 0.18)
                ctx.fillRect(0, instrH + 1, w, 1)

                const steel = ctx.createLinearGradient(0, 0, 0, instrH)
                steel.addColorStop(0, rgba(Theme.panelSteelHi, 0.95))
                steel.addColorStop(0.45, rgba(Theme.bezelBody, 0.9))
                steel.addColorStop(1, rgba(Theme.panelSteelLo, 1))
                ctx.fillStyle = steel
                ctx.fillRect(0, 0, w, instrH)

                ctx.fillStyle = rgba(Theme.panelSlot, 0.92)
                ctx.fillRect(0, 2.5, w, 2)

                ctx.strokeStyle = crit(Theme.panelTrace, 0.95)
                ctx.lineWidth = 1
                for (let x = 6; x < w - 6; x += 18) {
                    ctx.beginPath()
                    ctx.moveTo(x, 3.5)
                    ctx.lineTo(Math.min(x + 11, w - 6), 3.5)
                    ctx.stroke()
                }

                ctx.strokeStyle = crit(Theme.panelTraceDim, 0.8)
                ctx.beginPath()
                ctx.moveTo(0, 2)
                ctx.lineTo(w, 2)
                ctx.stroke()

                for (let x = 24; x < w - 24; x += 40) {
                    ctx.strokeStyle = rgba(Theme.panelSteelHi, 0.9)
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(x, 0.5)
                    ctx.lineTo(x, 2)
                    ctx.stroke()
                    ctx.beginPath()
                    ctx.moveTo(x, 5)
                    ctx.lineTo(x, instrH - 0.5)
                    ctx.stroke()
                    const idx = Math.floor(x / 40)
                    const lit = CriticalState.sunMode
                        ? (idx % 4 === CriticalState.ledStep)
                        : ((idx + CriticalState.ledStep) % 2 === 0)
                    const ledA = CriticalState.level > 0 ? (lit ? 1 : 0.2) : 0.95
                    ctx.fillStyle = (idx % 2 === 0)
                        ? crit(Theme.panelAmber, ledA)
                        : crit(Theme.panelTrace, ledA)
                    ctx.beginPath()
                    ctx.arc(x + 6, 1.2, lit ? 1.3 : 0.9, 0, 2 * Math.PI)
                    ctx.fill()
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.95)
                    ctx.fillRect(x + 12, 1, 5, 5)
                }

                const chevron = function(cx, dir) {
                    ctx.fillStyle = crit(Theme.panelTrace, 0.98)
                    ctx.beginPath()
                    ctx.moveTo(cx, 3.5)
                    ctx.lineTo(cx - 5 * dir, 0.5)
                    ctx.lineTo(cx - 5 * dir, instrH - 0.5)
                    ctx.closePath()
                    ctx.fill()
                }
                chevron(fx - 18, 1)
                chevron(fx + fw + 18, -1)

                const warnA = CriticalState.level > 0
                    ? (CriticalState.pulse ? 1 : 0.28) : 0.9
                for (let i = 0; i < 3; i++) {
                    const xl = 10 + i * 7
                    const xr = w - 15 - i * 7
                    ctx.fillStyle = crit(Theme.panelAmber, warnA)
                    ctx.fillRect(xl, 0, 3, instrH)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.85)
                    ctx.fillRect(xl + 3, 0, 2, instrH)
                    ctx.fillStyle = crit(Theme.panelAmber, warnA)
                    ctx.fillRect(xr, 0, 3, instrH)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.85)
                    ctx.fillRect(xr + 3, 0, 2, instrH)
                }
                ctx.restore()
            }

            // Panel del instrumento: bisel marcado, rejilla, LEDs de estado
            // multicolor y grabados. Solo en el tramo plano del labio.
            const panelDetails = function(cy, by) {
                const mid = fx + fw / 2
                const x0 = fx + rout + 4
                const x1 = fx + fw - rout - 4
                const span = x1 - x0
                const slots = Math.max(3, Math.min(7, Math.floor(span / 10)))
                const spacing = 8
                const start = mid - (slots - 1) * spacing / 2
                const colors = [Theme.hudGreen, Theme.hudGreen,
                    Theme.panelTrace, Theme.panelAmber, Theme.panelAlert]

                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.moveTo(x0, by)
                ctx.lineTo(x1, by)
                ctx.strokeStyle = rgba(Theme.bezelHighlight, 0.7)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(x0, by + 1)
                ctx.lineTo(x1, by + 1)
                ctx.strokeStyle = rgba(Theme.bezelShadow, 0.5)
                ctx.stroke()

                ctx.fillStyle = rgba(Theme.panelSlot, 0.95)
                const vents = [x0 + 1, x0 + 4, x1 - 6, x1 - 3]
                for (let i = 0; i < vents.length; i++) {
                    ctx.fillRect(vents[i], cy - 1.5, 2, 3)
                }

                for (let i = 0; i < slots; i++) {
                    const px = start + i * spacing
                    const col = colors[i % colors.length]
                    const lit = CriticalState.sunMode
                        ? (i % 4 === CriticalState.ledStep)
                        : ((i + CriticalState.ledStep) % 2 === 0)
                    const a = CriticalState.level > 0 ? (lit ? 1 : 0.18) : 0.95
                    ctx.beginPath()
                    ctx.arc(px, cy, 2.2, 0, 2 * Math.PI)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.9)
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(px, cy, lit ? 1.5 : 1.25, 0, 2 * Math.PI)
                    ctx.fillStyle = crit(col, a)
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(px - 0.35, cy - 0.35, 0.4, 0, 2 * Math.PI)
                    ctx.fillStyle = rgba(Theme.bezelHighlight, 0.85)
                    ctx.fill()
                }

                ctx.strokeStyle = rgba(Theme.panelTraceDim, 0.65)
                ctx.lineWidth = 1
                for (let i = -1; i <= 1; i++) {
                    ctx.beginPath()
                    ctx.moveTo(mid + i * 3, cy - 2.5)
                    ctx.lineTo(mid + i * 3, cy - 1.5)
                    ctx.stroke()
                }
            }

            // --- Masa unica: riel + marco, UN solo degradado ---
            // panelSteelLo se alcanza en y=railH, que es justo el color de la
            // banda metalica del riel en su borde. Asi riel y marco comparten
            // el mismo acero en toda la zona de contacto.
            const wash = ctx.createLinearGradient(0, 0, 0, h)
            wash.addColorStop(0, Theme.panelSteelHi)
            wash.addColorStop(0.35, Theme.bezelBody)
            wash.addColorStop(railH / h, Theme.panelSteelLo)
            wash.addColorStop(1, Qt.darker(Theme.panelSteelLo, 1.2))
            ctx.fillStyle = wash
            railPath()
            ctx.fill()
            railDetails()
            ctx.fillStyle = wash
            bezelPath()
            ctx.fill()

            // Contorno del riel: se pinta POR DETRAS del relleno, asi que
            // sobrevive unicamente lo que queda fuera de la silueta unida.
            ctx.save()
            ctx.globalCompositeOperation = "destination-over"
            ctx.lineWidth = 3
            ctx.strokeStyle = rgba(edge)
            railPath()
            ctx.stroke()
            ctx.restore()

            // Sin filete superior: el labio es acero macizo del mismo grosor
            // que el resto del marco (bezelMargin px).

            // --- Pantalla: mismo arco, linea superior mas alta -----------
            // El arco inferior sigue centrado en sy con radio sr, asi que el
            // marco no se toca. Solo sube la recta superior y aparecen dos
            // laterales rectos entre ella y el arco.
            const screenPath = function() {
                const top = root.screenTop
                ctx.beginPath()
                ctx.moveTo(sx, top)
                ctx.lineTo(sx + sw, top)
                ctx.lineTo(sx + sw, sy)
                ctx.arc(sx + sw - sr, sy, sr, 0, Math.PI / 2)
                ctx.lineTo(sx + sr, sy + sh)
                ctx.arc(sx + sr, sy, sr, Math.PI / 2, Math.PI)
                ctx.lineTo(sx, top)
                ctx.closePath()
            }

            // Rebaje oscuro y junta estrecha alrededor del visor. Todo se
            // recorta al marco para que no asome por las esquinas redondas.
            ctx.save()
            bezelPath()
            ctx.clip()
            screenPath()
            ctx.lineWidth = 5
            ctx.strokeStyle = rgba(shCol)
            ctx.stroke()
            screenPath()
            ctx.lineWidth = 2
            ctx.strokeStyle = rgba(gasket)
            ctx.stroke()

            screenPath()
            ctx.fillStyle = rgba(bg)
            ctx.fill()

            // Brillo y scanlines recortados a la forma de la pantalla.
            ctx.save()
            screenPath()
            ctx.clip()
            const green = Theme.hudGreen
            const glow = ctx.createRadialGradient(
                sx + sw / 2, sy + 16, 2, sx + sw / 2, sy + 16, 58)
            glow.addColorStop(0, rgba(green, 0.14))
            glow.addColorStop(1, rgba(green, 0))
            ctx.fillStyle = glow
            ctx.fillRect(0, 0, w, h)

            const sl = Theme.hudScanline
            ctx.strokeStyle = rgba(sl)
            ctx.lineWidth = 1
            for (let y = root.screenTop + 3; y < sy + sh; y += 3) {
                ctx.beginPath()
                ctx.moveTo(0, y + 0.5)
                ctx.lineTo(w, y + 0.5)
                ctx.stroke()
            }
            ctx.restore()

            // Filete interior del visor (no del equipo).
            screenPath()
            ctx.lineWidth = 1
            ctx.strokeStyle = rgba(hi, 0.4)
            ctx.stroke()
            ctx.restore()

            // Dos micro-tornillos con ranura en el tramo plano del bisel.
            const screws = [fx + rout + 4, fx + fw - rout - 4]
            for (let i = 0; i < screws.length; i++) {
                const screwY = h - 3
                ctx.beginPath()
                ctx.arc(screws[i], screwY, 1.1, 0, 2 * Math.PI)
                ctx.fillStyle = rgba(edge)
                ctx.fill()
                ctx.beginPath()
                ctx.arc(screws[i] - 0.35, screwY - 0.35, 0.35, 0, 2 * Math.PI)
                ctx.fillStyle = rgba(hi, 0.6)
                ctx.fill()
                ctx.beginPath()
                ctx.moveTo(screws[i] - 0.7, screwY)
                ctx.lineTo(screws[i] + 0.7, screwY)
                ctx.lineWidth = 0.8
                ctx.strokeStyle = rgba(gasket, 0.6)
                ctx.stroke()
            }

            // Bisel, LEDs, grabados y marcas sobre el labio inferior. El
            // filete va en y=62 para no caer sobre la junta del visor.
            panelDetails(61, 62)
        }

        Component.onCompleted: requestPaint()
    }

    // Efectos sobre la pantalla, recortados a la misma media capsula: grietas
    // en void, ondas de calor en sun. El Sol nunca rompe la pantalla.
    Canvas {
        id: screenFx
        x: root.screenX
        y: root.screenTop
        width: root.screenW
        height: root.screenH + root.screenRise
        opacity: CriticalState.level

        Connections {
            target: CriticalState
            function onScanChanged() { screenFx.requestPaint() }
            function onLevelChanged() { screenFx.requestPaint() }
            function onModeChanged() { screenFx.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = width
            const h = height
            const sr = root.screenR
            const c = CriticalState.alertColor
            const bright = CriticalState.alertBright
            ctx.clearRect(0, 0, w, h)

            // Mismo arco que el visor, con la franja nueva arriba (top).
            const top = root.screenRise
            ctx.save()
            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.lineTo(w, 0)
            ctx.lineTo(w, top)
            ctx.arc(w - sr, top, sr, 0, Math.PI / 2)
            ctx.lineTo(sr, h)
            ctx.arc(sr, top, sr, Math.PI / 2, Math.PI)
            ctx.lineTo(0, 0)
            ctx.closePath()
            ctx.clip()

            const g = ctx.createRadialGradient(w / 2, h, 1, w / 2, h, 46)
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b,
                CriticalState.voidMode ? 0.55 : 0.35))
            g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
            ctx.fillStyle = g
            ctx.fillRect(0, 0, w, h)

            if (CriticalState.voidMode) {
                const crack = function(pts, lw, alpha) {
                    ctx.beginPath()
                    ctx.moveTo(pts[0][0], pts[0][1])
                    for (let i = 1; i < pts.length; i++)
                        ctx.lineTo(pts[i][0], pts[i][1])
                    ctx.lineWidth = lw
                    ctx.strokeStyle = Qt.rgba(bright.r, bright.g, bright.b,
                        (bright.a > 0 ? bright.a : 1) * alpha)
                    ctx.stroke()
                }

                // El canvas subio `top` px: trasladamos las grietas para que
                // sigan en el mismo sitio absoluto que antes.
                ctx.save()
                ctx.translate(0, top)
                crack([[75, 44], [71, 35], [75, 28], [65, 21], [68, 12], [60, 5]],
                    1.4, 0.95)
                crack([[71, 35], [59, 31], [53, 24], [44, 25], [38, 18]], 1, 0.8)
                crack([[75, 28], [86, 25], [92, 17], [104, 15], [110, 8]], 1, 0.8)
                crack([[65, 21], [58, 12], [49, 10]], 0.8, 0.65)
                crack([[68, 12], [78, 9], [84, 3]], 0.8, 0.65)
                crack([[53, 24], [48, 33], [39, 36]], 0.7, 0.6)
                crack([[92, 17], [99, 26], [110, 28]], 0.7, 0.6)
                ctx.restore()
            } else {
                // Ondas de calor: lineas tenues que suben y se deforman.
                for (let k = 0; k < 5; k++) {
                    const baseY = h - 8 - k * 8
                        - ((CriticalState.scan * 8) % 8)
                    ctx.beginPath()
                    for (let x = 4; x <= w - 4; x += 4) {
                        const y = baseY + Math.sin(x / 13 + k * 1.3
                            + CriticalState.scan * 6.28) * 1.6
                        if (x === 4) ctx.moveTo(x, y)
                        else ctx.lineTo(x, y)
                    }
                    ctx.lineWidth = 1
                    ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.34 - k * 0.05)
                    ctx.stroke()
                }
                ctx.fillStyle = Qt.rgba(bright.r, bright.g, bright.b,
                    CriticalState.pulse ? 0.85 : 0.3)
                ctx.fillRect(w / 2 - 14, h - 3, 28, 2)
            }

            const sy = CriticalState.scan * h
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b,
                CriticalState.voidMode ? 0.5 : 0.3)
            ctx.fillRect(0, sy - 1, w, 2)
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.12)
            ctx.fillRect(0, sy - 5, w, 10)
            ctx.restore()
        }
        Component.onCompleted: requestPaint()
    }

    Text {
        x: root.screenX + 8
        y: root.screenTop + 3
        text: "SYS TIME"
        font.family: Theme.fontHud
        font.pixelSize: 6
        color: Theme.hudGreenDim
        visible: CriticalState.level < 0.5
    }

    Text {
        x: root.screenX + 8 + (CriticalState.jitter ? 1 : 0)
        y: root.screenTop + 1
        text: CriticalState.label
        font.family: Theme.fontHud
        font.pixelSize: 10
        font.bold: true
        color: CriticalState.jitter ? CriticalState.alertBright : CriticalState.alertColor
        opacity: CriticalState.level
        visible: CriticalState.level > 0
    }

    Rectangle {
        x: root.screenX + root.screenW - 11
        y: root.screenTop + 5
        width: 4
        height: 4
        radius: 2
        color: CriticalState.level > 0 ? CriticalState.alertColor : Theme.hudGreen
        opacity: CriticalState.level > 0
            ? (CriticalState.pulse ? 1 : 0.15)
            : ((root.now.getSeconds() % 2 === 0) ? 1 : 0.25)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: CriticalState.jitter
            ? CriticalState.level * 2 : 0
        y: root.screenY + 8
        text: Qt.formatTime(root.now, "hh:mm:ss")
        font.family: Theme.fontHud
        font.pixelSize: 14
        font.bold: true
        color: CriticalState.level > 0
            ? (CriticalState.jitter ? CriticalState.alertBright : CriticalState.alertColor)
            : Theme.hudGreen
        opacity: CriticalState.jitter ? 0.7 : 1
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: CriticalState.jitter
            ? -CriticalState.level * 2 : 0
        y: root.screenY + 27
        text: Qt.formatDate(root.now, "yyyy-MM-dd") + " "
              + root.hudWeekdays[root.now.getDay()]
        font.family: Theme.fontHud
        font.pixelSize: 10
        color: CriticalState.level > 0
            ? (CriticalState.jitter ? CriticalState.alertBright : CriticalState.alertColor)
            : Theme.hudGreen
        opacity: CriticalState.level > 0 ? 1 : 0.85
    }

    Rectangle {
        x: root.screenX + 25
        y: root.screenY + 39
        width: 100
        height: 1
        color: CriticalState.level > 0 ? CriticalState.alertColor : Theme.hudGreenDim
        opacity: CriticalState.level > 0 ? 0.5 : 0.35
    }

    Rectangle {
        x: root.screenX + 25
        y: root.screenY + 39
        width: 100 * (root.now.getSeconds() + 1) / 60
        height: 1
        color: CriticalState.level > 0 ? CriticalState.alertBright : Theme.hudGreen
    }

    // Toda la barra: al entrar aparecen las flechas y al clicar se alterna el
    // panel. La mascara de arriba habilita esta area sin cambiar el dibujo.
    MouseArea {
        id: barArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.barHovered = true
        onExited: root.barHovered = false
        onClicked: HoloBridge.toggle()
    }

    // Dos chevrons apuntando hacia abajo, del mismo verde que la hora. Se
    // dibujan con trapezoides para no depender de glifos de la fuente.
    Canvas {
        id: chevrons
        x: root.screenX + (root.screenW - 24) / 2
        y: root.screenY + 40
        width: 24
        height: 8
        opacity: (root.barHovered || root.holoActive) ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }

        onPaint: {
            const ctx = getContext("2d")
            const rgba = function(c, a) {
                return Qt.rgba(c.r, c.g, c.b, c.a * a)
            }
            ctx.clearRect(0, 0, width, height)
            ctx.fillStyle = rgba(Theme.hudBackground, 0.9)
            ctx.fillRect(0, 0, width, height)
            ctx.fillStyle = rgba(Theme.hudGreen, 1)
            for (let k = 0; k < 2; k++) {
                const ox = k * 12
                ctx.beginPath()
                ctx.moveTo(ox + 2, 1.5)
                ctx.lineTo(ox + 6, 5)
                ctx.lineTo(ox + 10, 1.5)
                ctx.lineTo(ox + 10, 3.5)
                ctx.lineTo(ox + 6, 7)
                ctx.lineTo(ox + 2, 3.5)
                ctx.closePath()
                ctx.fill()
            }
        }

        Component.onCompleted: requestPaint()
    }
}
