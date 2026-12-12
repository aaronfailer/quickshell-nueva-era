import QtQuick
import "."

// Agenda holografica: calendario mensual navegable, dias con eventos y alta /
// baja de eventos sobre HubStorage. Comparte la persistencia con el hub viejo.
Item {
    id: root

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property string selectedDay: HubStorage.keyOf(new Date())

    readonly property var monthNames: ["ENERO", "FEBRERO", "MARZO", "ABRIL",
        "MAYO", "JUNIO", "JULIO", "AGOSTO", "SEPTIEMBRE", "OCTUBRE",
        "NOVIEMBRE", "DICIEMBRE"]

    function dayKey(day) {
        return viewYear + "-" + ("0" + (viewMonth + 1)).slice(-2) + "-"
               + ("0" + day).slice(-2)
    }

    function levelFor(key) {
        const base = new Date()
        base.setHours(0, 0, 0, 0)
        const p = key.split("-").map(Number)
        const d = new Date(p[0], p[1] - 1, p[2])
        const diff = Math.round((d - base) / 86400000)
        if (diff === 0) return 3
        if (diff === 1) return 2
        if (diff > 1 && diff <= 7) return 1
        return 0
    }

    function colorFor(level) {
        if (level === 3) return Theme.holoRed
        if (level === 2) return Theme.holoAmber
        return Theme.holoCyan
    }

    function shiftMonth(delta) {
        let m = viewMonth + delta
        let y = viewYear
        if (m < 0) { m = 11; y-- }
        if (m > 11) { m = 0; y++ }
        viewMonth = m
        viewYear = y
    }

    // --- Calendario -------------------------------------------------------
    Item {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.top: parent.top
        anchors.topMargin: 6
        width: 196
        height: 110

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 196
            height: 16

            Text {
                width: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "‹"
                font.family: Theme.fontIcons
                font.pixelSize: 16
                color: navPrevMouse.containsMouse ? Theme.holoAmber : Theme.holoGreen
                MouseArea {
                    id: navPrevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(-1)
                }
            }
            Text {
                width: 156
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.monthNames[root.viewMonth] + " " + root.viewYear
                font.family: Theme.fontHud
                font.pixelSize: 10
                font.bold: true
                color: Theme.holoGreen
            }
            Text {
                width: 20
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: "›"
                font.family: Theme.fontIcons
                font.pixelSize: 16
                color: navNextMouse.containsMouse ? Theme.holoAmber : Theme.holoGreen
                MouseArea {
                    id: navNextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(1)
                }
            }
        }

        Row {
            anchors.top: parent.top
            anchors.topMargin: 17
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]
                Text {
                    width: 28
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: Theme.fontHud
                    font.pixelSize: 7
                    color: Theme.holoDim
                }
            }
        }

        Grid {
            id: dayGrid
            anchors.top: parent.top
            anchors.topMargin: 28
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 7
            rows: 6
            rowSpacing: 0
            columnSpacing: 0

            property int offset: (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7
            property int days: new Date(viewYear, viewMonth + 1, 0).getDate()

            Repeater {
                model: 42
                Item {
                    width: 28
                    height: 14
                    property int dayNumber: index - dayGrid.offset + 1
                    property bool valid: dayNumber > 0 && dayNumber <= dayGrid.days
                    property string key: valid ? root.dayKey(dayNumber) : ""
                    property var titles: valid ? HubStorage.titlesFor(key) : []
                    property int level: valid && titles.length > 0 ? root.levelFor(key) : 0

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        color: root.selectedDay === key
                            ? Qt.rgba(Theme.holoGreen.r, Theme.holoGreen.g,
                                      Theme.holoGreen.b, 0.28)
                            : (cellMouse.containsMouse
                                 ? Qt.rgba(Theme.holoGreen.r, Theme.holoGreen.g,
                                           Theme.holoGreen.b, 0.12)
                                 : "transparent")
                        border.width: root.selectedDay === key ? 1 : 0
                        border.color: Theme.holoGreen
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: valid ? String(dayNumber) : ""
                        font.family: Theme.fontHud
                        font.pixelSize: 8
                        color: valid ? Theme.holoGreen : "transparent"
                    }

                    Rectangle {
                        visible: valid && titles.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        width: 3
                        height: 3
                        radius: 1.5
                        color: root.colorFor(level)
                    }

                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: valid
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.selectedDay = key
                            newEvent.text = ""
                        }
                    }
                }
            }
        }
    }

    // --- Agenda del dia ---------------------------------------------------
    Item {
        anchors.left: parent.left
        anchors.leftMargin: 218
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.top: parent.top
        anchors.topMargin: 6
        height: 110

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Theme.holoLine
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.top: parent.top
            anchors.topMargin: 4
            text: "AGENDA // " + root.selectedDay
            font.family: Theme.fontHud
            font.pixelSize: 9
            font.bold: true
            color: Theme.holoCyan
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.top: parent.top
            anchors.topMargin: 20
            spacing: 1

            Repeater {
                model: HubStorage.titlesFor(root.selectedDay).slice(0, 3)
                delegate: Item {
                    width: parent.width
                    height: 18

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 24
                        elide: Text.ElideRight
                        text: "▸ " + modelData
                        font.family: Theme.fontHud
                        font.pixelSize: 8
                        color: Theme.holoGreen
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "×"
                        font.family: Theme.fontIcons
                        font.pixelSize: 12
                        color: delMouse.containsMouse ? Theme.holoRed : Theme.holoDim
                        MouseArea {
                            id: delMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: HubStorage.removeEvent(root.selectedDay, modelData)
                        }
                    }
                }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 5
            spacing: 6

            Rectangle {
                width: 320
                height: 20
                color: Theme.holoFill
                border.width: 1
                border.color: Theme.holoLine
                TextInput {
                    id: newEvent
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontHud
                    font.pixelSize: 8
                    color: Theme.holoGreen
                    selectByMouse: true
                    onAccepted: addNow()
                    Keys.onEscapePressed: HoloBridge.close()
                    function addNow() {
                        if (text.trim() !== "") {
                            HubStorage.addEvent(root.selectedDay, text)
                            text = ""
                        }
                    }
                }
            }
            Rectangle {
                width: 28
                height: 20
                color: addMouse.containsMouse ? Theme.holoFillHover : Theme.holoFill
                border.width: 1
                border.color: Theme.holoLine
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    font.family: Theme.fontIcons
                    font.pixelSize: 13
                    color: Theme.holoGreen
                }
                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: newEvent.addNow()
                }
            }
        }
    }
}
