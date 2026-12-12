import QtQuick
import "."

// Foco circular que cuelga apenas debajo de la barra superior. En reposo es un
// anillo tenue; cuando su widget se abre se enciende con el color del botón y
// dispara el haz hacia el mini panel. No tiene MouseArea: es solo la boca de
// proyección, el clic sigue en PanelWidgetButton.
Item {
    id: root

    property color capColor: Theme.widgetColor("bluetooth")
    property bool active: false

    // Se anima aparte para que Projection repinte el haz al encenderse y
    // apagarse, sin escribir alfas nuevas fuera de Theme.qml.
    property real beam: root.active ? 1 : 0
    Behavior on beam { NumberAnimation { duration: 190 } }

    width: Theme.topWidgetFocusSize
    height: Theme.topWidgetFocusSize

    Projection {
        anchors.horizontalCenter: parent.horizontalCenter
        // Projection nace en su borde inferior; girado 180° el resplandor
        // arranca en el foco y se desvanece hacia el panel.
        y: parent.height - 2
        width: 44
        height: 28
        rotation: 180
        beamColor: root.capColor
        intensity: root.beam
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: width / 2
        color: Qt.rgba(root.capColor.r, root.capColor.g, root.capColor.b, 0.16)
        opacity: root.beam
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.mix(root.capColor, Theme.bezelGasket,
            root.active ? 0.34 : 0.84)
        border.width: 1
        border.color: Theme.mix(root.capColor, Theme.bezelEdge,
            root.active ? 0.04 : 0.66)
        opacity: root.active ? 1 : 0.58

        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }

    Rectangle {
        width: 6
        height: 6
        anchors.centerIn: parent
        radius: width / 2
        color: Theme.mix(root.capColor, Theme.glassRipple,
            root.active ? 0.55 : 0.12)
        opacity: root.active ? 1 : 0.34

        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
}
