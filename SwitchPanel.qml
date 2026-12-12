import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."

FloatingWindow {
    id: root

    implicitWidth: 260
    implicitHeight: 96
    visible: true
    color: "transparent"

    // Titulo exacto: lo busca float-panel.sh por nombre y el fallback de abajo
    // por el mismo string. No cambiar ni en un lado ni en el otro.
    readonly property string panelTitle: "nueva-era - volver a mi config"
    title: root.panelTitle

    property string windowAddress: ""
    property bool isFloating: false
    property int attempts: 0

    // Hyprland no flotea las FloatingWindow por defecto: el script las pone
    // flotantes, les da el tamano y las centra. Se llama al conectar la ventana.
    onWindowConnected: Quickshell.execDetached([
        "bash", "/home/aaronfailer/.config/quickshell-nueva-era/float-panel.sh"
    ])

    // Fallback en QML: si el script no alcanza a encontrar la ventana (carrera
    // de arranque o campo title no disponible en la Lua de Hyprland), buscamos
    // la direccion con hyprctl y aplicamos lo mismo por direccion. Reintentamos
    // hasta que Hyprland reporte floating=true: el primer dispatch puede caer
    // mientras la ventana todavia se esta registrando.
    Process {
        id: clientsProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                let addr = ""
                let floating = false
                try {
                    const list = JSON.parse(text)
                    for (let i = 0; i < list.length; i++) {
                        if (list[i].title === root.panelTitle) {
                            addr = "address:" + String(list[i].address || "")
                            floating = list[i].floating === true
                            break
                        }
                    }
                } catch (e) {
                    addr = ""
                }
                if (!addr || addr === "address:") return
                root.windowAddress = addr
                root.isFloating = floating
                if (!floating) {
                    Hyprland.dispatch('hl.dsp.window.float({ action = "set", window = "'
                        + addr + '" })')
                    return
                }
                // Ya flotante: el tamano implicit del QML (260x96) se aplica
                // solo. Centrar una vez, sin repetir para no pelear con el user.
                Hyprland.dispatch('hl.dsp.window.resize({ x = 260, y = 96, window = "'
                    + addr + '" })')
                centerTimer.restart()
            }
        }
    }

    Timer {
        id: centerTimer
        interval: 200
        onTriggered: {
            if (!root.windowAddress) return
            Hyprland.dispatch('hl.dsp.window.center({ window = "'
                + root.windowAddress + '" })')
        }
    }

    Timer {
        interval: 400
        repeat: true
        running: !root.isFloating && root.attempts < 24
        onTriggered: {
            root.attempts++
            if (!clientsProc.running)
                clientsProc.exec(["hyprctl", "clients", "-j"])
        }
    }

    Component.onCompleted: clientsProc.exec(["hyprctl", "clients", "-j"])

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius8
        color: Theme.backgroundAlt
        border.color: Theme.border
        border.width: 1
        clip: true

        Column {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: titleBar
                width: parent.width
                height: 26
                color: Theme.surface

                Text {
                    anchors.centerIn: parent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize9
                    color: Theme.textMuted
                    text: "Proyecto nuevo · arrastrá para mover"
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.border
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeAllCursor
                    onPressed: root.startSystemMove()
                }
            }

            Item {
                width: parent.width
                height: parent.height - titleBar.height

                Rectangle {
                    anchors.centerIn: parent
                    width: 220
                    height: 44
                    radius: Theme.radius6
                    color: backButtonMouse.containsMouse ? Theme.accent : Theme.surface
                    border.color: Theme.glassBorderActive
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize12
                        font.weight: Theme.fontWeightMedium
                        color: backButtonMouse.containsMouse ? Theme.background : Theme.textPrimary
                        text: "Volver a mi config"
                    }

                    MouseArea {
                        id: backButtonMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached([
                            "bash", "/home/aaronfailer/.local/bin/qs-switch", "default"
                        ])
                    }
                }
            }
        }
    }
}
