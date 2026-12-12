import QtQuick
import "."

// Reproductor MPRIS del panel holografico: portada, pista, controles y un
// ecualizador que solo se mueve mientras hay reproduccion activa.
Item {
    id: root

    property real eqPhase: 0
    property string hoverBtn: ""

    Timer {
        interval: 120
        running: MediaService.playing
        repeat: true
        onTriggered: root.eqPhase += 0.35
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.top: parent.top
        anchors.topMargin: 6
        spacing: 8

        Rectangle {
            width: 42
            height: 42
            radius: 3
            color: Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine

            Image {
                id: coverImg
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
                visible: coverImg.status !== Image.Ready
                text: "♫"
                font.family: Theme.fontIcons
                font.pixelSize: 20
                color: Theme.holoDim
            }
        }

        Column {
            anchors.top: parent.top
            anchors.topMargin: 2
            width: 122
            spacing: 3

            Text {
                width: parent.width
                text: "◈ AUDIO // MPRIS"
                font.family: Theme.fontHud
                font.pixelSize: 8
                font.bold: true
                color: Theme.holoGreen
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: MediaService.title
                font.family: Theme.fontHud
                font.pixelSize: 9
                color: Theme.holoGreen
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: MediaService.artist
                      + (MediaService.identity ? "  ·  " + MediaService.identity : "")
                font.family: Theme.fontHud
                font.pixelSize: 8
                color: Theme.holoDim
            }

            Row {
                spacing: 3
                anchors.topMargin: 2
                Repeater {
                    model: 6
                    Rectangle {
                        width: 3
                        height: MediaService.playing
                            ? (3 + 9 * Math.abs(Math.sin(root.eqPhase + index * 0.7)))
                            : 3
                        color: index % 3 === 0 ? Theme.holoCyan : Theme.holoGreen
                        opacity: 0.9
                        Behavior on height {
                            NumberAnimation { duration: 110 }
                        }
                    }
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        spacing: 14

        Item {
            width: 30
            height: 28
            Text {
                anchors.centerIn: parent
                text: "◀◀"
                font.family: Theme.fontIcons
                font.pixelSize: 15
                color: root.hoverBtn === "prev" ? Theme.holoAmber : Theme.holoGreen
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hoverBtn = "prev"
                onExited: root.hoverBtn = ""
                onClicked: MediaService.previous()
            }
        }

        Rectangle {
            width: 38
            height: 28
            radius: 3
            color: root.hoverBtn === "play" ? Theme.holoFillHover : Theme.holoFill
            border.width: 1
            border.color: Theme.holoLine
            Text {
                anchors.centerIn: parent
                text: MediaService.playing ? "❚❚" : "▶"
                font.family: Theme.fontIcons
                font.pixelSize: 13
                color: Theme.holoGreen
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hoverBtn = "play"
                onExited: root.hoverBtn = ""
                onClicked: MediaService.toggle()
            }
        }

        Item {
            width: 30
            height: 28
            Text {
                anchors.centerIn: parent
                text: "▶▶"
                font.family: Theme.fontIcons
                font.pixelSize: 15
                color: root.hoverBtn === "next" ? Theme.holoAmber : Theme.holoGreen
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.hoverBtn = "next"
                onExited: root.hoverBtn = ""
                onClicked: MediaService.next()
            }
        }
    }
}
