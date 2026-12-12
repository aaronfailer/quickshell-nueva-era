import QtQuick
import QtQuick.Effects
import "."

// Un icono del anillo. Sale desde el centro con un delay escalonado segun su
// indice, creciendo el circulo y encogiendo el icono hasta su tamano final.
// Ahora el recorrido es en espiral: gira mientras se aleja del horizonte y
// vuelve a girar hacia adentro cuando el menu se cierra.
Item {
    id: root
    required property int index
    required property var modelData

    property var app: modelData
    property int total: 9
    property real cx: 210
    property real cy: 210
    property bool shown: false

    signal clicked()

    property real progress: 0

    Behavior on progress {
        SequentialAnimation {
            PauseAnimation { duration: root.index * 55 }
            NumberAnimation {
                duration: 420
                easing.type: Easing.OutCubic
            }
        }
    }

    onShownChanged: root.progress = root.shown ? 1 : 0

    readonly property real baseAngle: (root.index / Math.max(1, root.total))
                                      * 2 * Math.PI - Math.PI / 2
    // ~100 grados de giro extra que se consumen al salir. Como depende de
    // progress, al cerrar se invierte y el icono parece succionarse.
    readonly property real angle: root.baseAngle - 1.75 * (1 - root.progress)
    readonly property real radius: 145 * root.progress
    readonly property int baseSize: Math.max(26, Math.round(52 - root.index * 2.6))

    x: root.cx + Math.cos(root.angle) * root.radius - width / 2
    y: root.cy + Math.sin(root.angle) * root.radius - height / 2
    width: root.baseSize * (1.4 - 0.4 * root.progress)
    height: width
    opacity: Math.max(0.05, 1 - root.index * 0.045) * root.progress

    Image {
        id: img
        anchors.fill: parent
        source: "image://icon/"
            + (root.app && root.app.icon ? root.app.icon : "application-x-executable")
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
        visible: root.index !== root.total - 1
    }

    // Último icono: blur real, simulando que esta "mas lejos" del centro.
    MultiEffect {
        visible: root.index === root.total - 1
        source: img
        anchors.fill: img
        blurEnabled: true
        blur: 0.9
        blurMax: 32
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
