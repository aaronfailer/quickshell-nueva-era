import QtQuick
import Quickshell.Bluetooth
import "."

// Bluetooth compacto dentro del HubPanel circular: estado del adaptador,
// dispositivo principal y acciones rapidas sobre los dispositivos vinculados.
Item {
    id: root

    readonly property color accent: Theme.widgetColor(HoloWidgetBridge.openId)
    readonly property var adapter: Bluetooth.defaultAdapter

    property var devices: {
        const vals = Bluetooth.devices.values
        const list = []
        for (let i = 0; i < vals.length; i++) {
            const d = vals[i]
            if (d.connected || d.bonded) list.push(d)
        }
        list.sort(function(a, b) {
            return (b.connected ? 1 : 0) - (a.connected ? 1 : 0)
        })
        return list.slice(0, 3)
    }

    function nameOf(d) {
        return d && (d.name || d.deviceName) ? (d.name || d.deviceName) : (d ? d.address : "")
    }

    Column {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "BLUETOOTH"
            font.family: Theme.fontDisplay
            font.pixelSize: 10
            color: Theme.textMuted
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 12
            height: 32
            radius: Theme.radius8
            color: Theme.surface
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: HubWidgetState.btPowered ? "Encendido" : "Apagado"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize11
                color: HubWidgetState.btPowered ? Theme.accentBlueBright : Theme.textMuted
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 16
                radius: 8
                color: HubWidgetState.btPowered ? Theme.accentBlue : Theme.surfaceHover

                Rectangle {
                    x: HubWidgetState.btPowered ? parent.width - width - 2 : 2
                    y: 2
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.textPrimary

                    Behavior on x { NumberAnimation { duration: 160 } }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.adapter) root.adapter.enabled = !root.adapter.enabled
                }
            }
        }

        // Dispositivo principal: el que muestra el glifo en la camara.
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 12
            height: 34
            radius: Theme.radius8
            color: Theme.surfaceHover
            visible: HubWidgetState.hasBt || HubWidgetState.hasVirtual

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.fontIcons
                font.pixelSize: Theme.fontSize14
                color: root.accent
                text: HubWidgetState.hasBt
                      ? BluetoothUtil.iconFor(HubWidgetState.primary.icon)
                      : "\uF11B"
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 30
                anchors.right: batteryText.left
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize10
                color: Theme.textPrimary
                text: HubWidgetState.hasBt ? root.nameOf(HubWidgetState.primary) : "DualSense virtual"
            }

            Text {
                id: batteryText
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.fontData
                font.pixelSize: Theme.fontSize8
                color: Theme.accentGreen
                text: HubWidgetState.showBattery ? HubWidgetState.primaryBattery + "%" : ""
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "DISPOSITIVOS VINCULADOS"
            font.family: Theme.fontData
            font.pixelSize: Theme.fontSize8
            color: Theme.textDim
        }

        Repeater {
            model: root.devices

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 12
                height: 26
                radius: Theme.radius4
                color: rowMouse.containsMouse ? Theme.surfaceHover : "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontIcons
                    font.pixelSize: Theme.fontSize11
                    color: modelData.connected ? Theme.accentGreen : Theme.iconWidget
                    text: BluetoothUtil.iconFor(modelData.icon)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 26
                    anchors.right: action.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize9
                    color: modelData.connected ? Theme.textPrimary : Theme.textSecondary
                    text: root.nameOf(modelData)
                }

                Text {
                    id: action
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontData
                    font.pixelSize: Theme.fontSize8
                    color: modelData.connected ? Theme.accentRed : Theme.accentBlueBright
                    text: modelData.connected ? "DES" : "CON"
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!HubWidgetState.btPowered) return
                        if (modelData.connected) modelData.disconnect()
                        else modelData.connect()
                    }
                }
            }
        }
    }
}
