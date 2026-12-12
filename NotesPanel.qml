import QtQuick
import "."

Item {
    id: root

    Column {
        anchors.fill: parent
        anchors.topMargin: 2
        spacing: 4

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 10
            height: 140
            radius: 8
            color: Qt.rgba(1, 1, 1, 0.05)
            border.width: Theme.glassHairlineWidth
            border.color: Theme.glassInnerLine

            Flickable {
                anchors.fill: parent
                anchors.margins: 8
                contentWidth: width
                contentHeight: Math.max(editor.implicitHeight, height)
                clip: true

                TextEdit {
                    id: editor
                    width: parent.width
                    text: HubStorage.notes
                    wrapMode: TextEdit.Wrap
                    font.family: Theme.fontData
                    font.pixelSize: 9
                    color: Theme.textPrimary
                    selectByMouse: true
                    onTextChanged: saveTimer.restart()
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                visible: editor.text === ""
                text: "Escribí aquí tus notas..."
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textDim
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Text {
                text: "LIMPIAR"
                font.family: Theme.fontDisplay
                font.pixelSize: 9
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        editor.text = ""
                        HubStorage.saveNotes("")
                    }
                }
            }
            Text {
                text: editor.text.length + " CAR."
                font.family: Theme.fontData
                font.pixelSize: 8
                color: Theme.textDim
            }
        }
    }

    Timer {
        id: saveTimer
        interval: 700
        onTriggered: HubStorage.saveNotes(editor.text)
    }
}
