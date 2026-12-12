import QtQuick
import "."

// Version compacta del panel de volumen: cabe dentro del HubPanel circular.
// La logica (wpctl) vive en HubWidgetState; aca solo se muestra y se acciona.
Item {
    id: root

    readonly property color accent: Theme.widgetColor(HoloWidgetBridge.openId)

    Column {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 7

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "VOLUMEN"
            font.family: Theme.fontDisplay
            font.pixelSize: 10
            color: Theme.textMuted
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (HubWidgetState.muted ? "SILENCIADO" : Math.round(HubWidgetState.volume * 100) + "%")
            font.family: Theme.fontDisplay
            font.pixelSize: 20
            color: root.accent
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 14
            height: 10
            radius: 5
            color: Theme.surface

            Rectangle {
                width: parent.width * Math.min(HubWidgetState.volume / 1.2, 1)
                height: parent.height
                radius: parent.radius
                color: root.accent

                Behavior on width { NumberAnimation { duration: 180 } }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Rectangle {
                width: 52
                height: 34
                radius: Theme.radius8
                color: minusMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: Theme.border
                Text {
                    anchors.centerIn: parent
                    text: "−"
                    font.family: Theme.fontIcons
                    font.pixelSize: Theme.fontSize16
                    color: Theme.textPrimary
                }
                MouseArea {
                    id: minusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HubWidgetState.adjustVolume(-0.05)
                }
            }

            Rectangle {
                width: 52
                height: 34
                radius: Theme.radius8
                color: muteMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: HubWidgetState.muted ? Theme.accentYellow : Theme.border
                Text {
                    anchors.centerIn: parent
                    text: HubWidgetState.muted ? "󰝟" : "󰕾"
                    font.family: Theme.fontIcons
                    font.pixelSize: Theme.fontSize14
                    color: HubWidgetState.muted ? Theme.accentYellow : Theme.textPrimary
                }
                MouseArea {
                    id: muteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HubWidgetState.toggleMute()
                }
            }

            Rectangle {
                width: 52
                height: 34
                radius: Theme.radius8
                color: plusMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                border.width: 1
                border.color: Theme.border
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    font.family: Theme.fontIcons
                    font.pixelSize: Theme.fontSize16
                    color: Theme.textPrimary
                }
                MouseArea {
                    id: plusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HubWidgetState.adjustVolume(0.05)
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "SALIDA POR DEFECTO"
            font.family: Theme.fontData
            font.pixelSize: Theme.fontSize8
            color: Theme.textDim
        }
    }
}
