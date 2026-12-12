import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Aviso breve del imán de bordes. No toma input: es solo una capa visual sobre
// la pantalla mientras se arrastra una ventana con el botón ✥ de la píldora.
// Un borde = franja limitada al tramo de la ventana. Esquina = cuarto de
// pantalla + los dos bordes que toca, con un pulso suave.
PanelWindow {
    id: root

    property rect hintRect: Qt.rect(0, 0, 0, 0)
    property bool corner: false
    property bool active: false

    readonly property int screenX: screen ? screen.x : 0
    readonly property int screenY: screen ? screen.y : 0
    readonly property int screenW: screen ? screen.width : 1920
    readonly property int screenH: screen ? screen.height : 1080

    anchors.left: true
    anchors.top: true
    margins.left: 0
    margins.top: 0
    implicitWidth: root.screenW
    implicitHeight: root.screenH
    visible: root.active && root.hintRect.width > 0 && root.hintRect.height > 0

    color: "transparent"
    focusable: false
    aboveWindows: true
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-snap-hint"

    //Área destino: cuarto translúcido en esquina, franja más marcada en borde simple.
    Rectangle {
        x: root.hintRect.x
        y: root.hintRect.y
        width: root.hintRect.width
        height: root.hintRect.height
        radius: root.corner ? Theme.radius8 : Theme.radius3
        color: Qt.rgba(1, 1, 1,
            root.corner ? 0.18 : 0.28)
        border.width: Theme.glassBorderWidth
        border.color: Theme.glassBorderActive
        opacity: 0.85

        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: root.visible
            NumberAnimation { to: 0.45; duration: 420; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.9; duration: 420; easing.type: Easing.InOutSine }
        }
    }

    function touchesLeft() {
        return root.corner && root.hintRect.x <= root.screenX + 2
    }
    function touchesRight() {
        return root.corner
            && root.hintRect.x + root.hintRect.width >= root.screenX + root.screenW - 2
    }
    function touchesTop() {
        return root.corner && root.hintRect.y <= root.screenY + 2
    }
    function touchesBottom() {
        return root.corner
            && root.hintRect.y + root.hintRect.height >= root.screenY + root.screenH - 2
    }

    // Halo + línea viva en cada borde de pantalla que toca la esquina.
    Rectangle {
        visible: root.touchesLeft()
        x: root.screenX
        y: root.hintRect.y
        width: 22
        height: root.hintRect.height
        color: Qt.rgba(1, 1, 1, 0.16)
    }
    Rectangle {
        visible: root.touchesLeft()
        x: root.screenX
        y: root.hintRect.y
        width: 5
        height: root.hintRect.height
        color: Theme.glassBorderActive
    }
    Rectangle {
        visible: root.touchesRight()
        x: root.screenX + root.screenW - 22
        y: root.hintRect.y
        width: 22
        height: root.hintRect.height
        color: Qt.rgba(1, 1, 1, 0.16)
    }
    Rectangle {
        visible: root.touchesRight()
        x: root.screenX + root.screenW - 5
        y: root.hintRect.y
        width: 5
        height: root.hintRect.height
        color: Theme.glassBorderActive
    }
    Rectangle {
        visible: root.touchesTop()
        x: root.hintRect.x
        y: root.screenY
        width: root.hintRect.width
        height: 22
        color: Qt.rgba(1, 1, 1, 0.16)
    }
    Rectangle {
        visible: root.touchesTop()
        x: root.hintRect.x
        y: root.screenY
        width: root.hintRect.width
        height: 5
        color: Theme.glassBorderActive
    }
    Rectangle {
        visible: root.touchesBottom()
        x: root.hintRect.x
        y: root.screenY + root.screenH - 22
        width: root.hintRect.width
        height: 22
        color: Qt.rgba(1, 1, 1, 0.16)
    }
    Rectangle {
        visible: root.touchesBottom()
        x: root.hintRect.x
        y: root.screenY + root.screenH - 5
        width: root.hintRect.width
        height: 5
        color: Theme.glassBorderActive
    }
}
