import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "."

// Programas en segundo plano reales (items SNI), justo a la derecha del visor
// del dock. Son proyecciones verdes sobre el riel, igual que los iconos de apps
// del lado izquierdo. Las ventanas minimizadas ya no viven aca: se representan
// como chips sobre el icono de su aplicación.
PanelWindow {
    id: root

    property var menu: null

    readonly property int iconSize: 26
    readonly property int iconSpacing: 8
    readonly property int pad: 8
    readonly property int bandHeight: 34

    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int panelWidth: Math.max(root.iconSize + root.pad * 2,
        root.pad * 2 + root.entries.length * root.iconSize
        + Math.max(0, root.entries.length - 1) * root.iconSpacing)
    // Anclado al borde derecho del visor, publicado por AppDock. Se limita al
    // ancho de pantalla para que muchos SNI no se salgan por la derecha.
    readonly property int panelX: Math.max(4, Math.min(
        root.screenW - root.pad - root.panelWidth - 4,
        TrayBridge.sniOriginX))
    readonly property int panelY: Math.max(0, TrayBridge.iconBandY)

    property var entries: []
    property int cursorX: -1
    property int cursorY: -1

    anchors.left: true
    anchors.top: true
    margins.left: root.panelX
    margins.top: root.panelY
    implicitWidth: root.panelWidth
    implicitHeight: root.bandHeight

    visible: root.entries.length > 0
    color: "transparent"
    focusable: false
    aboveWindows: true
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-dock-tray"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region { item: maskItem }
    Item {
        id: maskItem
        anchors.fill: parent
    }

    function iconSource(icon) {
        if (!icon) return ""
        if (/^(file:|\/|image:\/\/)/.test(icon)) return icon
        return "image://icon/" + icon
    }

    // Solo SNI: nada de ventanas minimizadas agrupadas por clase.
    function rebuild() {
        const out = []
        const sniItems = (SystemTray.items && SystemTray.items.values)
            ? SystemTray.items.values : []

        for (var i = 0; i < sniItems.length; i++) {
            const it = sniItems[i]
            if (!it) continue
            const id = String(it.id || it.title || ("sni" + i))
            const name = String(it.title || it.id || "")
            out.push({
                kind: "sni",
                key: "sni:" + id,
                name: name,
                icon: String(it.icon || ""),
                item: it,
                windows: []
            })
        }

        root.entries = out
        TrayBridge.sniCount = out.length
        if (root.menu && root.menu.opened && root.menu.entry) {
            const key = root.menu.entry.key
            let stillThere = false
            for (var m = 0; m < root.entries.length; m++) {
                if (root.entries[m].key === key) { stillThere = true; break }
            }
            if (!stillThere) root.menu.close()
        }
    }

    function activate(entry) {
        if (!entry || !entry.item) return
        if (entry.item.onlyMenu) {
            root.openMenu(entry, root.entries.indexOf(entry))
            return
        }
        entry.item.activate()
    }

    function openMenu(entry, index) {
        if (!root.menu || !entry) return
        const iconX = root.panelX + root.pad
            + Math.max(0, index) * (root.iconSize + root.iconSpacing)
        root.menu.entry = entry
        root.menu.anchorX = iconX + root.iconSize / 2
        // El menu se abre ARRIBA del icono proyectado.
        root.menu.anchorY = root.panelY
        root.menu.ownerX = iconX
        root.menu.ownerY = root.panelY
        root.menu.ownerW = root.iconSize
        root.menu.ownerH = root.iconSize
        root.menu.openAbove = true
        root.menu.opened = true
    }

    Component.onCompleted: root.rebuild()

    Connections {
        target: Hyprland
        function onRawEvent() { root.rebuild() }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        onTriggered: root.rebuild()
    }

    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m) return
                root.cursorX = parseInt(m[1], 10)
                root.cursorY = parseInt(m[2], 10)
            }
        }
    }

    Timer {
        interval: 600
        running: true
        repeat: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: root.iconSpacing

        Repeater {
            model: root.entries

            delegate: Item {
                width: root.iconSize
                height: root.bandHeight

                Projection {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height
                    width: root.iconSize + 16
                    height: 40
                    beamColor: Theme.holoGreen
                    intensity: 0.85
                }

                Item {
                    id: circle
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    width: root.iconSize
                    height: root.iconSize

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -4
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.holoGreen
                        opacity: area.containsMouse
                            ? Theme.opacitySubtle : Theme.opacityFaint

                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: area.containsMouse ? Theme.holoFillHover : "transparent"
                        border.width: area.containsMouse ? 2 : 1
                        border.color: area.containsMouse
                            ? Theme.holoGreen : Theme.holoLine

                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on border.color { ColorAnimation { duration: 140 } }
                    }

                    Image {
                        id: img
                        anchors.centerIn: parent
                        width: root.iconSize - 4
                        height: root.iconSize - 4
                        source: root.iconSource(modelData.icon)
                        sourceSize.width: root.iconSize - 4
                        sourceSize.height: root.iconSize - 4
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        asynchronous: true
                    }

                    MultiEffect {
                        source: img
                        anchors.fill: img
                        visible: img.status === Image.Ready
                        colorization: 1
                        colorizationColor: Theme.holoGreen
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: img.status !== Image.Ready
                        text: modelData.kind === "sni" ? "◆" : "▣"
                        font.family: Theme.fontIcons
                        font.pixelSize: 12
                        color: Theme.holoGreen
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (mouse.button === Qt.LeftButton) root.activate(modelData)
                            else if (mouse.button === Qt.RightButton)
                                root.openMenu(modelData, index)
                        }
                    }
                }
            }
        }
    }
}
