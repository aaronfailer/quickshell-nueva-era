import QtQuick
import "."

// Unico contenido de la pantalla del deck: el menu de aplicaciones y el
// interruptor de apagado. El selector de workspaces se mudó al riel superior.
Item {
    id: root

    Column {
        anchors.centerIn: parent
        spacing: 2

        Item {
            width: 62
            height: 19

            Text {
                id: menuGlyph
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: CriticalState.jitter
                    ? CriticalState.level * 2 : 0
                text: "☰"
                font.family: Theme.fontIcons
                font.pixelSize: 15
                color: CriticalState.level > 0
                    ? (CriticalState.jitter ? CriticalState.alertBright : CriticalState.alertColor)
                    : (menuArea.containsMouse ? Theme.holoGreen : Theme.holoDim)
                opacity: (CriticalState.level > 0 && CriticalState.jitter)
                    ? 0.6 : 1
            }

            MouseArea {
                id: menuArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    DockPowerBridge.close()
                    MenuBridge.toggleRequested()
                }
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: CriticalState.level > 0 ? CriticalState.alertColor : Theme.holoLine
            opacity: CriticalState.level > 0 ? 0.75 : 1
        }

        Item {
            width: 62
            height: 19

            Text {
                id: powerGlyph
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: CriticalState.jitter
                    ? -CriticalState.level * 2 : 0
                text: "⏻"
                font.family: Theme.fontIcons
                font.pixelSize: 14
                color: CriticalState.level > 0
                    ? (CriticalState.jitter ? CriticalState.alertBright : CriticalState.alertColor)
                    : (powerArea.containsMouse ? Theme.holoGreen : Theme.holoDim)
                opacity: (CriticalState.level > 0 && CriticalState.jitter)
                    ? 0.6 : 1
            }

            MouseArea {
                id: powerArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MenuBridge.menuOpen = false
                    const p = powerArea.mapToGlobal(
                        Qt.point(powerArea.width / 2, powerArea.height / 2))
                    DockPowerBridge.toggle(p.x, p.y)
                }
            }
        }
    }
}
