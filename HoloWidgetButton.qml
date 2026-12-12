import QtQuick
import "."

// Glifo verde proyectado desde la barra larga. El haz nace en el riel (arriba)
// y se desvanece hasta el icono; el icono cuelga debajo como una gota de luz.
Item {
    id: root

    property string glyph: "◆"
    property string label: ""
    property bool active: false
    property int beamHeight: 16
    // Posicion del haz respecto al icono. Se fija desde TopWidgetRail para que
    // el resplandor no se mueva cuando subimos o bajamos solo los glifos.
    property int beamY: -root.beamHeight

    signal clicked()

    width: 30
    height: 30

    Projection {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.beamY
        width: 44
        height: root.beamHeight
        rotation: 180
        beamColor: Theme.holoGreen
        intensity: root.active ? 1 : 0.72
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.active ? Theme.holoFillHover : "transparent"
        border.width: root.active ? 2 : 1
        border.color: root.active ? Theme.holoGreen : Theme.holoLine

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        font.family: Theme.fontIcons
        font.pixelSize: 16
        color: root.active ? Theme.holoGreen : Theme.holoDim
    }

    Text {
        anchors.top: parent.bottom
        anchors.topMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        visible: area.containsMouse
        text: root.label
        font.family: Theme.fontHud
        font.pixelSize: 8
        color: Theme.holoGreen
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
