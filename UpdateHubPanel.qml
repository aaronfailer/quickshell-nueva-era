import QtQuick
import Quickshell
import Quickshell.Io
import "."

// Actualizacion, mirrors y limpieza dentro del HubPanel circular. Se conserva
// la funcion del widget anterior (abrir cada script en kitty) y se cambia
// unicamente la forma: botones compactos con tokens de Theme.
Item {
    id: root

    readonly property color accent: Theme.widgetColor(HoloWidgetBridge.openId)

    readonly property var actions: [
        {
            label: "ACTUALIZAR",
            glyph: "󰓦",
            script: Quickshell.shellPath("scripts/update-system.sh")
        },
        {
            label: "MIRRORS",
            glyph: "󰙡",
            script: Quickshell.shellPath("scripts/update-mirrors.sh")
        },
        {
            label: "LIMPIAR",
            glyph: "󰟬",
            script: Quickshell.shellPath("scripts/clean-system.sh")
        }
    ]

    Column {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 10

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "SISTEMA"
            font.family: Theme.fontDisplay
            font.pixelSize: 10
            color: Theme.textMuted
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            Repeater {
                model: root.actions

                Item {
                    required property var modelData
                    width: 56
                    height: 78

                    Process {
                        id: actionProcess
                        command: ["kitty", "-e", "bash", modelData.script]
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            width: 52
                            height: 52
                            radius: 26
                            color: actionMouse.containsMouse
                                   ? Qt.rgba(root.accent.r, root.accent.g,
                                             root.accent.b, Theme.opacityFaint)
                                   : Theme.backgroundAlt
                            border.width: actionMouse.containsMouse ? 2 : 1
                            border.color: actionMouse.containsMouse ? root.accent : Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                font.family: Theme.fontIcons
                                font.pixelSize: 22
                                color: actionMouse.containsMouse ? root.accent : Theme.textSecondary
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
                            color: actionMouse.containsMouse ? root.accent : Theme.textMuted
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "SE ABRE EN TERMINAL"
            font.family: Theme.fontData
            font.pixelSize: Theme.fontSize8
            color: Theme.textDim
        }
    }
}
