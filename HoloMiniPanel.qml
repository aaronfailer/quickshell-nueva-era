import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// Mini holograma de uno de los cinco widgets que cuelgan fuera de la barra
// superior. Mismo lenguaje visual que HoloPanel (interferencia, scanlines,
// X / Escape / clic fuera), pero con el contenido real de cada panel y un
// tamano acorde a lo que muestra. Solo puede haber uno abierto a la vez.
PanelWindow {
    id: root

    readonly property string panelId: HoloWidgetBridge.openId
    readonly property color accent: Theme.widgetColor(root.panelId)
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080

    function panelW() {
        switch (root.panelId) {
            case "bluetooth": return 266
            case "keyboard": return 266
            case "volume": return 236
            default: return 252
        }
    }
    function panelH() {
        switch (root.panelId) {
            case "bluetooth": return 236
            case "keyboard": return 236
            case "volume": return 186
            default: return 196
        }
    }
    function titleFor() {
        switch (root.panelId) {
            case "bluetooth": return "BLUETOOTH"
            case "volume": return "VOLUMEN"
            case "stream": return "STREAM"
            case "keyboard": return "TECLADO"
            case "update": return "ACTUALIZAR"
            default: return ""
        }
    }

    readonly property int sourceX: HoloWidgetBridge.sourceX
        || HoloWidgetBridge.iconX
    readonly property int sourceY: HoloWidgetBridge.sourceY
        || HoloWidgetBridge.iconY
    readonly property int originX: Math.max(4, Math.min(
        root.screenW - root.panelW() - 4,
        Math.floor(root.sourceX - root.panelW() / 2)))
    readonly property int originY: Math.max(4, Math.min(
        root.screenH - root.panelH() - 4,
        Math.floor(root.sourceY + Theme.topWidgetPanelGap)))

    property bool windowVisible: false
    property bool closing: false
    property real reveal: 0
    property real tick: 0

    property Component btComponent: Component { BluetoothHubPanel {} }
    property Component volComponent: Component { VolumeHubPanel {} }
    property Component streamComponent: Component { StreamHubPanel {} }
    property Component keyboardComponent: Component { KeyboardHubPanel {} }
    property Component updateComponent: Component { UpdateHubPanel {} }

    function componentFor(id) {
        switch (id) {
            case "bluetooth": return root.btComponent
            case "volume": return root.volComponent
            case "stream": return root.streamComponent
            case "keyboard": return root.keyboardComponent
            case "update": return root.updateComponent
            default: return null
        }
    }

    function syncServices() {
        HubWidgetState.streamOpen = (root.panelId === "stream")
        HubWidgetState.keyboardOpen = (root.panelId === "keyboard")
    }

    function show() {
        root.closing = false
        root.reveal = 0
        root.windowVisible = true
        root.syncServices()
        Qt.callLater(function() { root.reveal = 1 })
        focusTimer.restart()
    }

    function close() {
        if (!root.windowVisible || root.closing) return
        root.closing = true
        root.reveal = 0
        HubWidgetState.streamOpen = false
        HubWidgetState.keyboardOpen = false
        closeTimer.restart()
    }

    anchors.left: true
    anchors.top: true
    margins.left: root.originX
    margins.top: root.originY
    implicitWidth: root.panelW()
    implicitHeight: root.panelH()

    visible: root.windowVisible
    color: "transparent"
    focusable: true
    aboveWindows: false
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-holo-widget"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    mask: Region {
        x: 0
        y: 0
        width: root.panelW()
        height: root.panelH()
    }

    Connections {
        target: HoloWidgetBridge
        function onOpenIdChanged() {
            if (HoloWidgetBridge.openId !== "") root.show()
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
        Keys.onEscapePressed: HoloWidgetBridge.close()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "fullscreen" && event.data !== "0")
                HoloWidgetBridge.close()
        }
    }

    // Cierre por clic fuera, con la posicion real del cursor. El botón y su
    // foco cuentan como "adentro" para no cerrarse al soltar.
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m || !root.windowVisible) return
                if (Date.now() - HoloWidgetBridge.openedAt < 400) return
                const x = parseInt(m[1], 10)
                const y = parseInt(m[2], 10)
                const insidePanel = x >= root.originX
                    && x <= root.originX + root.panelW()
                    && y >= root.originY
                    && y <= root.originY + root.panelH()
                const insideButton = Math.abs(x - HoloWidgetBridge.iconX) <= 24
                    && Math.abs(y - HoloWidgetBridge.iconY) <= 24
                const insideFocus = Math.abs(x - root.sourceX) <= 18
                    && Math.abs(y - root.sourceY) <= 18
                if (!insidePanel && !insideButton && !insideFocus)
                    HoloWidgetBridge.close()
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

    // Contenedor animado: entra desde abajo con interferencia tipo TV viejo.
    Item {
        id: frame
        anchors.fill: parent
        opacity: root.reveal
        y: (1 - root.reveal) * 22

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.widgetBackground(root.accent)
            border.width: 1
            border.color: Theme.withAlpha(root.accent, 0.34)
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

                ctx.strokeStyle = Theme.withAlpha(root.accent, 0.05)
                ctx.lineWidth = 1
                for (let y = 4; y < h; y += 4) {
                    ctx.beginPath()
                    ctx.moveTo(0, y + 0.5)
                    ctx.lineTo(w, y + 0.5)
                    ctx.stroke()
                }

                ctx.fillStyle = Theme.withAlpha(root.accent, 0.18)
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
                function onAccentChanged() { noiseCanvas.requestPaint() }
            }
        }

        // Pulso de interferencia fuerte solo durante la aparicion.
        Rectangle {
            anchors.fill: parent
            radius: 6
            color: root.accent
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
                text: root.titleFor()
                font.family: Theme.fontHud
                font.pixelSize: 11
                color: root.accent
            }

            Text {
                id: closeBtn
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: closeMouse.containsMouse ? Theme.holoRed : root.accent
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HoloWidgetBridge.close()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.withAlpha(root.accent, 0.34)
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.topMargin: 6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8

            Loader {
                anchors.fill: parent
                sourceComponent: root.componentFor(root.panelId)
            }
        }
    }
}
