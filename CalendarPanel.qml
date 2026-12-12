import QtQuick
import "."

// Calendario mensual dentro del circulo. Los dias con eventos llevan un punto
// naranja (manana), amarillo (esta semana) o rojo (hoy).
Item {
    id: root

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property string selectedDay: HubStorage.keyOf(new Date())

    readonly property var monthNames: ["ENERO", "FEBRERO", "MARZO", "ABRIL", "MAYO", "JUNIO",
        "JULIO", "AGOSTO", "SEPTIEMBRE", "OCTUBRE", "NOVIEMBRE", "DICIEMBRE"]

    function dayKey(day) {
        return viewYear + "-" + ("0" + (viewMonth + 1)).slice(-2) + "-" + ("0" + day).slice(-2)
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
        if (level === 3) return Theme.accentRed
        if (level === 2) return Theme.accentOrange
        return Theme.accentYellow
    }

    function shiftMonth(delta) {
        let m = viewMonth + delta
        let y = viewYear
        if (m < 0) { m = 11; y-- }
        if (m > 11) { m = 0; y++ }
        viewMonth = m
        viewYear = y
    }

    Item {
        anchors.centerIn: parent
        width: 222
        height: 208

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 200
            height: 20

            Text {
                width: 22
                anchors.verticalCenter: parent.verticalCenter
                text: "‹"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(-1)
                }
            }
            Text {
                width: 156
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.monthNames[root.viewMonth] + " " + root.viewYear
                font.family: Theme.fontDisplay
                font.pixelSize: 11
                color: Theme.accent
            }
            Text {
                width: 22
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: "›"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: Theme.textSecondary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(1)
                }
            }
        }

        Row {
            anchors.top: parent.top
            anchors.topMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]
                Text {
                    width: 28
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: Theme.fontData
                    font.pixelSize: 8
                    color: Theme.textDim
                }
            }
        }

        Grid {
            id: dayGrid
            anchors.top: parent.top
            anchors.topMargin: 36
            anchors.horizontalCenter: parent.horizontalCenter
            columns: 7
            rows: 6
            rowSpacing: 1
            columnSpacing: 0

            property int offset: (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7
            property int days: new Date(viewYear, viewMonth + 1, 0).getDate()

            Repeater {
                model: 42
                Item {
                    width: 28
                    height: 18
                    property int dayNumber: index - dayGrid.offset + 1
                    property bool valid: dayNumber > 0 && dayNumber <= dayGrid.days
                    property string key: valid ? root.dayKey(dayNumber) : ""
                    property var titles: valid ? HubStorage.titlesFor(key) : []
                    property int level: valid && titles.length > 0 ? root.levelFor(key) : 0

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 3
                        color: root.selectedDay === key
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.30)
                            : (cellMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                        border.width: root.selectedDay === key ? 1 : 0
                        border.color: Theme.glassBorderActive
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: valid ? String(dayNumber) : ""
                        font.family: Theme.fontData
                        font.pixelSize: 9
                        color: valid ? Theme.textPrimary : "transparent"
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

        Column {
            anchors.top: parent.top
            anchors.topMargin: 150
            anchors.horizontalCenter: parent.horizontalCenter
            width: 200
            spacing: 2

            Text {
                width: parent.width
                text: "AGENDA  " + root.selectedDay
                font.family: Theme.fontDisplay
                font.pixelSize: 8
                color: Theme.textSecondary
            }

            Repeater {
                model: HubStorage.titlesFor(root.selectedDay).slice(0, 2)
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: "• " + modelData
                    font.family: Theme.fontData
                    font.pixelSize: 8
                    color: Theme.textPrimary
                }
            }

            Row {
                width: parent.width
                spacing: 4
                Rectangle {
                    width: 168
                    height: 18
                    radius: 4
                    color: Qt.rgba(1, 1, 1, 0.06)
                    border.width: Theme.glassHairlineWidth
                    border.color: Theme.glassInnerLine
                    TextInput {
                        id: newEvent
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontData
                        font.pixelSize: 8
                        color: Theme.textPrimary
                        selectByMouse: true
                        onAccepted: addNow()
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
                    height: 18
                    radius: 4
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.25)
                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        font.family: Theme.fontIcons
                        font.pixelSize: 13
                        color: Theme.textPrimary
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: newEvent.addNow()
                    }
                }
            }
        }
    }
}
