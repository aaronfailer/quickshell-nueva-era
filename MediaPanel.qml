import QtQuick
import "."

Item {
    id: root

    Column {
        anchors.fill: parent
        anchors.topMargin: 2
        spacing: 5

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 80
            height: 80
            radius: 7
            color: Qt.rgba(1, 1, 1, 0.05)
            border.width: Theme.glassHairlineWidth
            border.color: Theme.glassInnerLine

            Image {
                id: cover
                anchors.fill: parent
                anchors.margins: 2
                source: MediaService.coverUrl
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: cover.status !== Image.Ready
                text: "♫"
                font.family: Theme.fontIcons
                font.pixelSize: 30
                color: Theme.textDim
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: MediaService.title
            font.family: Theme.fontDisplay
            font.pixelSize: 11
            color: Theme.textPrimary
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: MediaService.artist + (MediaService.identity ? "  ·  " + MediaService.identity : "")
            font.family: Theme.fontData
            font.pixelSize: 8
            color: Theme.textSecondary
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Text {
                text: "◀◀"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MediaService.previous()
                }
            }

            Rectangle {
                width: 36
                height: 36
                radius: 18
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
                border.width: Theme.glassHairlineWidth
                border.color: Theme.glassBorderActive
                Text {
                    anchors.centerIn: parent
                    text: MediaService.playing ? "❚❚" : "▶"
                    font.family: Theme.fontIcons
                    font.pixelSize: 15
                    color: Theme.textPrimary
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MediaService.toggle()
                }
            }

            Text {
                text: "▶▶"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MediaService.next()
                }
            }
        }
    }
}
