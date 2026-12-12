pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Hyprland
import "."

// Estado compartido de los cuatro widgets del hub. Es la "logica" de los
// widgets del config anterior, adaptada al lenguaje visual de nueva-era:
// aca viven el volumen, el stream, el teclado y el estado Bluetooth; los
// botones y los paneles circulares solo consultan estas propiedades.
Item {
    id: root
    width: 0
    height: 0
    visible: false

    property real volume: 1.0
    property bool muted: false

    property bool streamOpen: false
    property bool keyboardOpen: false

    readonly property bool btPowered: Bluetooth.defaultAdapter !== null
                                      && Bluetooth.defaultAdapter.enabled
    readonly property var primary: BluetoothUtil.primaryDevice()
    readonly property bool hasBt: primary !== null
    readonly property bool hasVirtual: !hasBt && GamepadStore.present
    readonly property int primaryBattery: hasBt ? BluetoothUtil.batteryFor(primary)
                                                : (hasVirtual ? GamepadStore.battery : -1)
    readonly property bool showBattery: primaryBattery >= 0

    readonly property color volumeColor: root.muted ? Theme.textMuted
                                                    : (root.volume > 1.0 ? Theme.accentYellow : Theme.accentBlueBright)
    readonly property color streamColor: StreamStore.on ? Theme.accentBlueBright
                                                        : ((StreamStore.sunshineOn || StreamStore.tailscaleOn)
                                                           ? Theme.accentYellow : Theme.textMuted)
    readonly property color keyboardColor: KeyboardStore.ready ? Theme.accentGreen : Theme.textMuted
    readonly property color bluetoothColor: (root.btPowered || root.hasVirtual)
                                            ? (root.hasBt || root.hasVirtual ? Theme.accentGreen : Theme.accentBlueBright)
                                            : Theme.textMuted

    onStreamOpenChanged: {
        StreamStore.active = streamOpen
        if (streamOpen) StreamStore.refresh()
    }

    onKeyboardOpenChanged: {
        KeyboardStore.active = keyboardOpen
        if (!keyboardOpen) {
            KeyboardStore.consumeOneShot()
            KeyboardStore.clearPending()
        }
    }

    // Un fullscreen no debe dejar el teclado flotante atrapado detras.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "fullscreen" && event.data !== "0")
                root.keyboardOpen = false
        }
    }

    // --- Volumen (wpctl) ---------------------------------------------------
    function parseVolume(text) {
        if (!text || text.trim() === "") return
        root.muted = text.includes("MUTED")
        const match = text.match(/[\d.]+/)
        if (match) root.volume = parseFloat(match[0])
    }

    Process {
        id: volReader
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            id: volOut
            waitForEnd: true
        }
        running: true
        onExited: root.parseVolume(volOut.text)
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: volReader.running = true
    }

    Process {
        id: volSet
        property string target: "0.50"
        command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", target]
        onExited: volReader.running = true
    }

    Process {
        id: volMute
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        onExited: volReader.running = true
    }

    function setVolume(v) {
        volSet.target = Math.max(0, Math.min(1.2, v)).toFixed(2)
        volSet.running = true
    }

    function adjustVolume(delta) {
        root.setVolume(root.volume + delta)
    }

    function toggleMute() {
        volMute.running = true
    }

    // --- Lightbar del gamepad ----------------------------------------------
    // Al conectar un DS4 por Bluetooth, reafirma el azul de jugador 1 porque
    // otros reportes (p.ej. audio de padspeaker) pueden dejarlo en blanco.
    property var lightbarSeen: ({})
    property bool lightbarPending: false

    Timer {
        id: lightbarPoll
        interval: 3000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.syncLightbar()
    }

    Timer {
        id: lightbarDelay
        interval: 1500
        repeat: false
        onTriggered: lightbarProc.running = true
    }

    Process {
        id: lightbarProc
        command: [Quickshell.shellPath("scripts/ds4-lightbar.py"), "--tries", "3"]
        onExited: root.lightbarPending = false
    }

    function syncLightbar() {
        if (root.lightbarPending) return

        const vals = Bluetooth.devices.values
        const seen = {}
        let isNew = false
        for (let i = 0; i < vals.length; i++) {
            const d = vals[i]
            if (!d.connected || d.icon !== "input-gaming") continue
            seen[d.address] = true
            if (!root.lightbarSeen[d.address]) isNew = true
        }
        root.lightbarSeen = seen
        if (isNew) {
            root.lightbarPending = true
            lightbarDelay.restart()
        }
    }
}
