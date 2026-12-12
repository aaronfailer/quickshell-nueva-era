import QtQuick
import "."

// Estado y accion del streamer (Sunshine + Tailscale), en formato compacto.
Item {
    id: root

    Column {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 7

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "STREAMER DE PANTALLA"
            font.family: Theme.fontDisplay
            font.pixelSize: 10
            color: Theme.textMuted
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: StreamStore.statusLabel
            font.family: Theme.fontDisplay
            font.pixelSize: 15
            color: StreamStore.on ? Theme.accentBlueBright
                                  : (StreamStore.sunshineOn || StreamStore.tailscaleOn
                                     ? Theme.accentYellow : Theme.textPrimary)
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            Row {
                spacing: 4
                Rectangle {
                    width: 7
                    height: 7
                    radius: 3.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: StreamStore.sunshineOn ? Theme.accentBlueBright : Theme.textDim
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SUNSHINE"
                    font.family: Theme.fontData
                    font.pixelSize: Theme.fontSize8
                    color: StreamStore.sunshineOn ? Theme.textPrimary : Theme.textDim
                }
            }

            Row {
                spacing: 4
                Rectangle {
                    width: 7
                    height: 7
                    radius: 3.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: StreamStore.tailscaleOn ? Theme.accentGreen : Theme.textDim
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "TAILSCALE"
                    font.family: Theme.fontData
                    font.pixelSize: Theme.fontSize8
                    color: StreamStore.tailscaleOn ? Theme.textPrimary : Theme.textDim
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: StreamStore.tailIp !== ""
            text: StreamStore.tailIp
            font.family: Theme.fontData
            font.pixelSize: Theme.fontSize9
            color: Theme.textSecondary
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 24
            height: 38
            radius: Theme.radius8
            color: mainMouse.containsMouse ? Theme.surfaceHover : Theme.surface
            border.width: 1
            border.color: StreamStore.confirming ? Theme.accentYellow : Theme.border
            opacity: StreamStore.busy ? Theme.opacityDisabled : 1

            Text {
                anchors.centerIn: parent
                text: StreamStore.confirming ? "CONFIRMAR" : (StreamStore.on ? "DESACTIVAR" : "ACTIVAR")
                font.family: Theme.fontDisplay
                font.pixelSize: 11
                color: StreamStore.confirming ? Theme.accentYellow : Theme.textPrimary
            }

            MouseArea {
                id: mainMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (!StreamStore.busy) StreamStore.toggle()
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 16
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: StreamStore.confirming
            text: StreamStore.confirmHint
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize8
            color: Theme.accentYellow
        }
    }
}
