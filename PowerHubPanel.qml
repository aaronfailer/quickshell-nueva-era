import QtQuick
import Quickshell
import Quickshell.Io
import "."

// Acciones de session en el HubPanel circular. Igual que el widget anterior:
// un clic ejecuta directamente la accion (sin confirmacion intermedia).
// Los colores salen de Theme; no se escriben hex aca.
Item {
    id: root

    readonly property var actions: [
        {
            label: "APAGAR",
            glyph: "⏻",
            cmd: ["systemctl", "poweroff"],
            color: Theme.accentRed
        },
        {
            label: "REINICIAR",
            glyph: "↺",
            cmd: ["systemctl", "reboot"],
            color: Theme.accentYellow
        },
        {
            label: "SUSPENDER",
            glyph: "⏾",
            cmd: ["systemctl", "suspend"],
            color: Theme.accentGreen
        },
        {
            label: "SALIR",
            glyph: "󰍃",
            cmd: ["bash", "-c", Quickshell.env("HOME") + "/.local/bin/hyprctl-exit"],
            color: Theme.accentBlueBright
        }
    ]

    Grid {
        anchors.centerIn: parent
        columns: 2
        rows: 2
        spacing: 14

        Repeater {
            model: root.actions

            Item {
                required property var modelData
                width: 78
                height: 78

                Process {
                    id: actionProcess
                    command: modelData.cmd
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 8

                    Rectangle {
                        width: 56
                        height: 56
                        radius: 28
                        color: actionMouse.containsMouse
                               ? Qt.rgba(modelData.color.r, modelData.color.g,
                                         modelData.color.b, Theme.opacityFaint)
                               : Theme.backgroundAlt
                        border.width: actionMouse.containsMouse ? 2 : 1
                        border.color: actionMouse.containsMouse ? modelData.color : Theme.border

                        Text {
                            anchors.centerIn: parent
                            text: modelData.glyph
                            font.family: Theme.fontIcons
                            font.pixelSize: 22
                            color: actionMouse.containsMouse ? modelData.color : Theme.textSecondary
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: actionProcess.running = true
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        font.family: Theme.fontData
                        font.pixelSize: Theme.fontSize8
                        color: actionMouse.containsMouse ? modelData.color : Theme.textMuted
                    }
                }
            }
        }
    }
}
