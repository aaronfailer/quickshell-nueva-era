import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// Panel holografico proyectado desde el reloj. Nace debajo de la barra de
// 640 px, con barrido de interferencia tipo TV viejo, haces de proyeccion y
// cuatro modulos interactivos: sistema, audio, clima y agenda.
PanelWindow {
    id: root

    // Diseno interno en 640x320, escalado 1.5x: toda la tipografia, barras,
    // rejilla y animated effects crecen juntos sin rehacer cada tarjeta.
    readonly property int designW: 640
    readonly property int designH: 320
    readonly property real zoom: 1.5
    readonly property int panelW: Math.round(root.designW * root.zoom)
    readonly property int panelH: Math.round(root.designH * root.zoom)
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int originX: Math.max(0, Math.floor(
        (root.screenW - root.panelW) / 2))
    readonly property int originY: Theme.topClockBottom

    property bool windowVisible: false
    property bool closing: false
    property real reveal: 0
    property real tick: 0
    property int openedAt: 0
    property var now: new Date()

    anchors.left: true
    anchors.top: true
    margins.left: root.originX
    margins.top: root.originY
    implicitWidth: root.panelW
    implicitHeight: root.panelH

    visible: root.windowVisible
    color: "transparent"
    focusable: true
    aboveWindows: false
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-holo"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    mask: Region {
        x: 0
        y: 0
        width: root.panelW
        height: root.panelH
    }

    function show() {
        root.closing = false
        root.openedAt = Date.now()
        root.reveal = 0
        root.windowVisible = true
        Qt.callLater(function() { root.reveal = 1 })
        focusTimer.restart()
    }

    function close() {
        if (!root.windowVisible || root.closing) return
        root.closing = true
        root.reveal = 0
        closeTimer.restart()
    }

    function refreshAll() {
        StatsService.refresh()
        WeatherService.refresh()
    }

    Connections {
        target: HoloBridge
        function onOpenChanged() {
            if (HoloBridge.open) root.show()
            else root.close()
        }
    }

    Timer {
        id: closeTimer
        interval: 360
        onTriggered: {
            root.windowVisible = false
            root.closing = false
        }
    }

    Timer {
        id: focusTimer
        interval: 90
        onTriggered: keySurface.forceActiveFocus()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Timer {
        interval: 90
        running: root.windowVisible
        repeat: true
        onTriggered: {
            root.tick += 1
            bgCanvas.requestPaint()
        }
    }

    // Escape incluso si el foco esta en un TextInput del calendario.
    Item {
        id: keySurface
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: HoloBridge.close()
    }

    // Cierre por fullscreen: un juego a pantalla completa no debe dejar el
    // holograma flotando por encima.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "fullscreen" && event.data !== "0")
                HoloBridge.close()
        }
    }

    // Clic fuera: se consulta la posicion real del cursor. La franja del reloj
    // cuenta como "adentro" para que su propio click haga el toggle.
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m || !HoloBridge.open || root.closing) return
                if (Date.now() - root.openedAt < 450) return
                const x = parseInt(m[1], 10)
                const y = parseInt(m[2], 10)
                const inPanel = x >= root.originX
                    && x <= root.originX + root.panelW
                    && y >= root.originY
                    && y <= root.originY + root.panelH
                const inClock = y <= 64
                    && x >= root.originX
                    && x <= root.originX + root.panelW
                if (!inPanel && !inClock) HoloBridge.close()
            }
        }
    }

    Timer {
        interval: 260
        running: HoloBridge.open
        repeat: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    // Superficie de diseno 640x320 escalada al tamano final. Al escalar el
    // contenedor completo crecen anche rejilla, haces, fuentes y controles.
    Item {
        id: holoSurface
        width: root.designW
        height: root.designH
        scale: root.zoom
        transformOrigin: Item.TopLeft

        // --- Fondo: rejilla, scanlines, corchetes, haces e interferencia --
        Canvas {
        id: bgCanvas
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            const w = width
            const h = height
            const rgba = function(c, a) {
                return Qt.rgba(c.r, c.g, c.b, c.a * a)
            }

            ctx.clearRect(0, 0, w, h)

            const framePath = function(r) {
                ctx.beginPath()
                ctx.moveTo(r, 0)
                ctx.lineTo(w - r, 0)
                ctx.quadraticCurveTo(w, 0, w, r)
                ctx.lineTo(w, h - r)
                ctx.quadraticCurveTo(w, h, w - r, h)
                ctx.lineTo(r, h)
                ctx.quadraticCurveTo(0, h, 0, h - r)
                ctx.lineTo(0, r)
                ctx.quadraticCurveTo(0, 0, r, 0)
                ctx.closePath()
            }

            framePath(6)
            // 0.72 del token por 0.70 de este fill = 0.50 efectivo: el
            // wallpaper se ve a traves del holograma sin perder el marco.
            ctx.fillStyle = rgba(Theme.holoBackground, 0.70)
            ctx.fill()
            ctx.lineWidth = 1
            ctx.strokeStyle = rgba(Theme.holoGreen, 0.72)
            ctx.stroke()

            // Rejilla de instrumento y scanlines, recortadas al panel.
            ctx.save()
            framePath(6)
            ctx.clip()

            ctx.strokeStyle = rgba(Theme.holoGrid, 1)
            ctx.lineWidth = 1
            for (let x = 20; x < w; x += 20) {
                ctx.beginPath()
                ctx.moveTo(x + 0.5, 0)
                ctx.lineTo(x + 0.5, h)
                ctx.stroke()
            }
            for (let y = 20; y < h; y += 20) {
                ctx.beginPath()
                ctx.moveTo(0, y + 0.5)
                ctx.lineTo(w, y + 0.5)
                ctx.stroke()
            }

            ctx.strokeStyle = rgba(Theme.holoScan, 1)
            for (let y = 3; y < h; y += 3) {
                ctx.beginPath()
                ctx.moveTo(0, y + 0.5)
                ctx.lineTo(w, y + 0.5)
                ctx.stroke()
            }

            // Haces de proyeccion que bajan desde las flechas del reloj.
            ctx.fillStyle = rgba(Theme.holoBeam, 1)
            ctx.beginPath()
            ctx.moveTo(316, 0)
            ctx.lineTo(324, 0)
            ctx.lineTo(546, 58)
            ctx.lineTo(94, 58)
            ctx.closePath()
            ctx.fill()
            ctx.strokeStyle = rgba(Theme.holoGreen, 0.22)
            ctx.beginPath()
            ctx.moveTo(318, 0)
            ctx.lineTo(168, 56)
            ctx.moveTo(322, 0)
            ctx.lineTo(472, 56)
            ctx.stroke()
            ctx.fillStyle = rgba(Theme.holoGreen, 0.5)
            ctx.fillRect(316, 0, 8, 2)

            // Barrido lento de CRT.
            const sweep = (root.tick * 3) % h
            ctx.fillStyle = rgba(Theme.holoGreen, 0.10)
            ctx.fillRect(0, sweep, w, 2)
            ctx.fillStyle = rgba(Theme.holoCyan, 0.05)
            ctx.fillRect(0, sweep + 2, w, 8)

            // Interferencia fuerte solo durante la aparicion.
            if (root.reveal < 0.999) {
                const k = 1 - root.reveal
                for (let i = 0; i < 12; i++) {
                    const sy = (root.tick * 41 + i * 53) % h
                    const sh = 2 + (i % 5) * 2
                    const off = Math.sin(root.tick * 1.7 + i * 2.3) * 14 * k
                    ctx.fillStyle = rgba(i % 4 === 0 ? Theme.holoAmber
                        : Theme.holoGreen, 0.34 * k)
                    ctx.fillRect(off, sy, w, sh)
                }
            }
            ctx.restore()

            // Corchetes de encuadre.
            ctx.strokeStyle = rgba(Theme.holoGreen, 0.9)
            ctx.lineWidth = 2
            const c = 14
            const L = 16
            const corners = [[c, c, 1, 1], [w - c, c, -1, 1],
                [c, h - c, 1, -1], [w - c, h - c, -1, -1]]
            for (let i = 0; i < corners.length; i++) {
                const p = corners[i]
                ctx.beginPath()
                ctx.moveTo(p[0], p[1] + p[3] * L)
                ctx.lineTo(p[0], p[1])
                ctx.lineTo(p[0] + p[2] * L, p[1])
                ctx.stroke()
            }
        }

        Component.onCompleted: requestPaint()
    }

    Connections {
        target: root
        function onRevealChanged() { bgCanvas.requestPaint() }
    }

    // Todo el contenido sube desde abajo mientras se estabiliza la señal.
    Item {
        anchors.fill: parent
        opacity: root.reveal
        y: (1 - root.reveal) * 54
        scale: 0.97 + 0.03 * root.reveal

        Behavior on opacity {
            NumberAnimation { duration: 300 }
        }
        Behavior on y {
            NumberAnimation { duration: 460; easing.type: Easing.OutCubic }
        }

        // --- Cabecera -----------------------------------------------------
        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 34

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "◈ NUEVA-ERA // HOLO-DISPLAY"
                font.family: Theme.fontHud
                font.pixelSize: 12
                font.bold: true
                color: Theme.holoGreen
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 232
                anchors.verticalCenter: parent.verticalCenter
                text: "PROYECCIÓN ACTIVA  ·  " + Qt.formatTime(root.now, "hh:mm:ss")
                font.family: Theme.fontHud
                font.pixelSize: 8
                color: Theme.holoDim
            }

            Text {
                id: refreshBtn
                anchors.right: parent.right
                anchors.rightMargin: 44
                anchors.verticalCenter: parent.verticalCenter
                text: "⟳"
                font.family: Theme.fontIcons
                font.pixelSize: 17
                color: refreshMouse.containsMouse ? Theme.holoAmber : Theme.holoCyan
                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.refreshAll()
                }
            }

            Text {
                id: closeBtn
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                font.family: Theme.fontIcons
                font.pixelSize: 20
                color: closeMouse.containsMouse ? Theme.holoRed : Theme.holoGreen
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HoloBridge.close()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.holoLine
            }
        }

        // --- Modulo: sistema ----------------------------------------------
        Rectangle {
            x: 8
            y: 40
            width: 196
            height: 124
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine
            HoloStatsCard { anchors.fill: parent }
        }

        // --- Modulo: audio -------------------------------------------------
        Rectangle {
            x: 212
            y: 40
            width: 204
            height: 124
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine
            HoloMediaCard { anchors.fill: parent }
        }

        // --- Modulo: clima -------------------------------------------------
        Rectangle {
            x: 424
            y: 40
            width: 208
            height: 124
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine
            HoloWeatherCard { anchors.fill: parent }
        }

        // --- Modulo: agenda ------------------------------------------------
        Rectangle {
            x: 8
            y: 170
            width: 624
            height: 120
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine
            HoloCalendarCard { anchors.fill: parent }
        }

        // --- Tira de telemetria -------------------------------------------
        Rectangle {
            x: 8
            y: 296
            width: 624
            height: 18
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine

            Text {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: "SYS ONLINE  ▮  CPU " + Math.round(StatsService.cpu * 100)
                      + "%  ▮  RAM " + Math.round(StatsService.ram * 100)
                      + "%  ▮  GPU " + Math.round(StatsService.gpu * 100)
                      + "%  ▮  MPRIS " + (MediaService.identity || "—")
                      + "  ▮  " + Qt.formatDate(root.now, "yyyy-MM-dd hh:mm:ss")
                font.family: Theme.fontHud
                font.pixelSize: 8
                color: Theme.holoCyan
            }
        }
    }
    }
}
