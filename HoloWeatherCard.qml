import QtQuick
import "."

// Clima de General Fernández Oro (Open-Meteo, sin clave) con icono, temperatura,
// sensacion, humedad, viento y las proximas horas. Boton de refresh propio.
Item {
    id: root

    property bool refreshHover: false

    Column {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.topMargin: 6
        anchors.bottomMargin: 4
        spacing: 1

        Item {
            width: parent.width
            height: 13

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "◈ CLIMA // GENERAL FERNÁNDEZ ORO"
                font.family: Theme.fontHud
                font.pixelSize: 8
                font.bold: true
                color: Theme.holoGreen
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "⟳"
                font.family: Theme.fontIcons
                font.pixelSize: 14
                color: root.refreshHover ? Theme.holoAmber : Theme.holoDim
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.refreshHover = true
                    onExited: root.refreshHover = false
                    onClicked: WeatherService.refresh()
                }
            }
        }

        Item {
            width: parent.width
            height: 34

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.icon
                font.family: Theme.fontIcons
                font.pixelSize: 28
                color: Theme.holoAmber
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.temp
                font.family: Theme.fontHud
                font.pixelSize: 26
                font.bold: true
                color: Theme.holoGreen
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: WeatherService.condition + "   " + WeatherService.minMax
            font.family: Theme.fontHud
            font.pixelSize: 8
            color: Theme.holoCyan
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: "SENS " + WeatherService.feels + "   HUM " + WeatherService.humidity
                  + "   VIENTO " + WeatherService.wind
            font.family: Theme.fontHud
            font.pixelSize: 8
            color: Theme.holoDim
        }

        Item {
            width: parent.width
            height: 26

            Row {
                anchors.fill: parent
                Repeater {
                    model: WeatherService.hourly
                    delegate: Item {
                        width: 44
                        height: parent.height
                        property var info: modelData
                        Column {
                            anchors.centerIn: parent
                            spacing: 0
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: info.hour
                                font.family: Theme.fontHud
                                font.pixelSize: 7
                                color: Theme.holoDim
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: info.icon
                                font.family: Theme.fontIcons
                                font.pixelSize: 11
                                color: Theme.holoAmber
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: info.temp
                                font.family: Theme.fontHud
                                font.pixelSize: 8
                                color: Theme.holoGreen
                            }
                        }
                    }
                }
            }
        }
    }
}
