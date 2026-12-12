import QtQuick
import "."

// Boton macizo incrustado en la banda metalica del riel superior. Misma
// receta que los interruptores de WindowControls: cascara negra, tapa
// esmaltada con bisel, brillo arriba y hundimiento de 1 px al presionar.
// No es un holograma: no hay haz, halo ni proyeccion.
Item {
    id: root

    property string glyph: "◆"
    property string label: ""
    property color capColor: Theme.accentBlue
    property bool active: false

    signal clicked()

    width: Theme.topWidgetSize
    height: Theme.topWidgetSize

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.bezelGasket
        border.width: 1
        border.color: root.active || area.containsMouse
            ? Theme.bezelHighlight : Theme.bezelEdge

        Behavior on border.color { ColorAnimation { duration: 120 } }
    }

    Rectangle {
        width: parent.width * 0.74
        height: parent.height * 0.74
        anchors.centerIn: parent
        anchors.verticalCenterOffset: area.pressed ? 1 : 0
        radius: width / 2
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Theme.mix(root.capColor, Theme.glassRipple,
                    area.pressed ? 0.12 : (root.active ? 0.58 : 0.45))
            }
            GradientStop { position: 0.5; color: root.capColor }
            GradientStop {
                position: 1.0
                color: Theme.mix(root.capColor, Theme.bezelEdge,
                    area.pressed ? 0.55 : 0.68)
            }
        }
        border.width: 1
        border.color: Theme.mix(root.capColor, Theme.glassRipple,
            root.active || area.containsMouse ? 0.48 : 0.24)

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 2
            width: parent.width * 0.4
            height: 4
            radius: 2
            color: Theme.glassRipple
            opacity: area.pressed ? 0.12
                : (root.active || area.containsMouse ? 0.44 : 0.28)
        }
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: area.pressed ? 1 : 0
        text: root.glyph
        font.family: Theme.fontIcons
        font.pixelSize: 14
        font.weight: Theme.fontWeightBold
        color: Theme.textPrimary
        style: Text.Raised
        styleColor: Theme.bezelShadow
    }

    Text {
        anchors.top: parent.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        visible: area.containsMouse
        text: root.label
        font.family: Theme.fontHud
        font.pixelSize: 8
        color: Theme.mix(root.capColor, Theme.glassRipple, 0.55)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
