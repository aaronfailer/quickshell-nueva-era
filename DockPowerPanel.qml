import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// Panel de apagado que cuelga sobre la barra inferior. Mismo lenguaje visual
// que la lista de workspaces (marco holo, scanlines, X / Escape / clic fuera),
// pero anclado arriba del deck y en overlay para no quedar tras las ventanas.
PanelWindow {
    id: root

    readonly property int panelW: 226
    readonly property int panelH: 220
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080

    // Centrado en la media luna del dock, sin depender de las coordenadas que
    // devuelve el clic: el boton ⏻ siempre esta en el centro del deck.
    readonly property int originX: Math.max(4, Math.min(
        root.screenW - root.panelW - 4,
        Math.floor((root.screenW - root.panelW) / 2)))
    readonly property int originY: Math.max(4, Math.floor(
        root.screenH - 48 - root.panelH - 18))

    property bool windowVisible: false
    property bool closing: false
    property real reveal: 0
    property real tick: 0

    function show() {
        root.closing = false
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

    anchors.left: true
    anchors.top: true
    margins.left: root.originX
    margins.top: root.originY
    implicitWidth: root.panelW
    implicitHeight: root.panelH

    visible: root.windowVisible
    color: "transparent"
    focusable: true
    aboveWindows: true
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-power"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    mask: Region {
        x: 0
        y: 0
        width: root.panelW
        height: root.panelH
    }

    Connections {
        target: DockPowerBridge
        function onOpenChanged() {
            if (DockPowerBridge.open) root.show()
            else root.close()
        }
    }

    Timer {
        id: closeTimer
        interval: 320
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
        interval: 95
        running: root.windowVisible
        repeat: true
        onTriggered: {
            root.tick += 1
            noiseCanvas.requestPaint()
        }
    }

    Item {
        id: keySurface
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: DockPowerBridge.close()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "fullscreen" && event.data !== "0")
                DockPowerBridge.close()
        }
    }

    // Cierre por clic fuera. El deck y el boton que abrio el panel cuentan
    // como "adentro" para que el clic inicial no lo cierre al soltar.
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m || !root.windowVisible) return
                if (Date.now() - DockPowerBridge.openedAt < 400) return
                const x = parseInt(m[1], 10)
                const y = parseInt(m[2], 10)
                const insidePanel = x >= root.originX
                    && x <= root.originX + root.panelW
                    && y >= root.originY
                    && y <= root.originY + root.panelH
                const deckLeft = Math.floor((root.screenW - 640) / 2)
                    + Math.floor((640 - 96) / 2)
                const insideDeck = x >= deckLeft && x <= deckLeft + 96
                    && y >= root.screenH - 48 && y <= root.screenH
                const insideIcon = Math.abs(x - DockPowerBridge.iconX) <= 24
                    && Math.abs(y - DockPowerBridge.iconY) <= 24
                if (!insidePanel && !insideDeck && !insideIcon)
                    DockPowerBridge.close()
            }
        }
    }

    Timer {
        interval: 260
        running: root.windowVisible
        repeat: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    Item {
        id: frame
        anchors.fill: parent
        opacity: root.reveal
        // Sale del deck hacia arriba: arranca mas abajo y sube a su sitio.
        y: (1 - root.reveal) * 18

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.holoBackground
            border.width: 1
            border.color: Theme.holoLine
        }

        Canvas {
            id: noiseCanvas
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d")
                const w = width
                const h = height
                ctx.clearRect(0, 0, w, h)
                ctx.save()
                ctx.beginPath()
                ctx.rect(0, 0, w, h)
                ctx.clip()

                const scan = Theme.holoScan
                ctx.strokeStyle = Qt.rgba(scan.r, scan.g, scan.b, scan.a)
                ctx.lineWidth = 1
                for (let y = 4; y < h; y += 4) {
                    ctx.beginPath()
                    ctx.moveTo(0, y + 0.5)
                    ctx.lineTo(w, y + 0.5)
                    ctx.stroke()
                }

                const line = Theme.holoLine
                ctx.fillStyle = Qt.rgba(line.r, line.g, line.b, 0.18)
                const sweep = (root.tick * 17) % (h + 60) - 30
                ctx.fillRect(0, sweep, w, 2)
                for (let i = 0; i < 3; i++) {
                    const by = ((root.tick * 37 + i * 79) % (h + 20)) - 10
                    ctx.fillRect(0, by, w, 1)
                }
                ctx.restore()
            }
            Component.onCompleted: requestPaint()
            Connections {
                target: root
                function onTickChanged() { noiseCanvas.requestPaint() }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.holoGreen
            opacity: (1 - root.reveal) * 0.16
        }

        Rectangle {
            id: header
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 32
            color: "transparent"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "APAGADO"
                font.family: Theme.fontHud
                font.pixelSize: 11
                color: Theme.holoGreen
            }

            Text {
                id: closeBtn
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: closeMouse.containsMouse ? Theme.holoRed : Theme.holoGreen
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DockPowerBridge.close()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.holoLine
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.topMargin: 6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8

            // Sin anchors este Item mediria 0x0 y la rejilla 2x2 se saldria
            // del panel: solo se veria el ultimo boton.
            PowerHubPanel {
                anchors.fill: parent
            }
        }
    }
}
