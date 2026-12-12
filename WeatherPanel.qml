import QtQuick
import "."

Item {
    id: root

    Column {
        anchors.fill: parent
        spacing: 3

        Item {
            width: parent.width
            height: 56
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.icon
                font.family: Theme.fontIcons
                font.pixelSize: 34
                color: Theme.accentYellow
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherService.temp
                font.family: Theme.fontDisplay
                font.pixelSize: 32
                color: Theme.textPrimary
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: WeatherService.condition
            font.family: Theme.fontData
            font.pixelSize: 9
            color: Theme.textSecondary
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.10)
        }

        Grid {
            width: parent.width
            columns: 2
            rowSpacing: 2
            columnSpacing: 6
            rows: 3

            function item(label, value) {
                return label + ":  " + value
            }

            Text {
                width: (parent.width - 6) / 2
                text: "SENSACIÓN  " + WeatherService.feels
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textSecondary
            }
            Text {
                width: (parent.width - 6) / 2
                text: "HUMEDAD  " + WeatherService.humidity
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textSecondary
            }
            Text {
                width: (parent.width - 6) / 2
                text: "VIENTO  " + WeatherService.wind
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textSecondary
            }
            Text {
                width: (parent.width - 6) / 2
                text: "MÍN/MÁX  " + WeatherService.minMax
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textSecondary
            }
            Text {
                width: parent.width
                text: WeatherService.place
                font.family: Theme.fontData
                font.pixelSize: 7
                color: Theme.textDim
            }
        }

        Item {
            width: parent.width
            height: 32
            Row {
                anchors.centerIn: parent
                spacing: 8
                Repeater {
                    model: WeatherService.hourly
                    Column {
                        spacing: 1
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.hour
                            font.family: Theme.fontData
                            font.pixelSize: 7
                            color: Theme.textDim
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            font.family: Theme.fontIcons
                            font.pixelSize: 13
                            color: Theme.accentYellow
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.temp
                            font.family: Theme.fontDisplay
                            font.pixelSize: 10
                            color: Theme.textPrimary
                        }
                    }
                }
            }
        }
    }
}
