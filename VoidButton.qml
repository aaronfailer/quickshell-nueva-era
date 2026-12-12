import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Tercer cuerpo celeste: un agujero negro que asoma por debajo del marco del
// reloj. En reposo solo se ve la mitad inferior (como un semicirculo de 26 px,
// el doble de visible que la gota de Sol/Luna); al acercar el mouse se desliza
// y se muestra completo, con el mismo tamano de gota. Al clic absorbe el Sol y
// la Luna y restaura el wallpaper monochrome original.
PanelWindow {
    id: root

    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int winW: 88
    readonly property int winH: 64
    readonly property int holeRadius: 26
    readonly property int originX: Math.floor(root.screenW / 2)
        - Math.floor(root.winW / 2)
    readonly property real holeY: root.drop * root.holeRadius

    property real drop: 0
    property real domeOpen: 0
    property bool handleHovered: false

    anchors.left: true
    anchors.top: true
    margins.left: root.originX
    margins.top: Theme.topClockBottom
    implicitWidth: root.winW
    implicitHeight: root.winH

    // No compite con los paneles que se despliegan desde el reloj.
    visible: !HoloBridge.open && HoloWidgetBridge.openId === ""
        && !WorkspaceBridge.open && !DockPowerBridge.open
        && !MenuBridge.menuOpen

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-void-button"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Solo Captura el circulo: el resto de la ventana deja pasar clics al
    // holograma que vive justo debajo.
    mask: Region {
        shape: RegionShape.Ellipse
        item: maskItem
    }

    Item {
        id: maskItem
        x: root.winW / 2 - root.holeRadius
        y: root.holeY - root.holeRadius
        width: root.holeRadius * 2
        height: width
    }

    // El domo tiene su propio movimiento: se abre nada mas entrar el hover y
    // no se desvanece, porque no comparte el OutBack del agujero. La pausa se
    // hace con PauseAnimation: NumberAnimation no tiene propiedad `delay`.
    NumberAnimation {
        id: domeOpenAnim
        target: root
        property: "domeOpen"
        to: 1
        duration: 260
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: domeCloseAnim
        PauseAnimation { duration: 240 }
        NumberAnimation {
            target: root
            property: "domeOpen"
            to: 0
            duration: 260
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: dropOpenAnim
        PauseAnimation { duration: 280 }
        NumberAnimation {
            target: root
            property: "drop"
            to: 1
            duration: 300
            easing.type: Easing.OutBack
        }
    }

    NumberAnimation {
        id: dropCloseAnim
        target: root
        property: "drop"
        to: 0
        duration: 300
        easing.type: Easing.OutBack
    }

    function animateDome(to) {
        domeOpenAnim.stop()
        domeCloseAnim.stop()
        if (to === 1) domeOpenAnim.restart()
        else domeCloseAnim.restart()
    }

    function animateDrop(to) {
        dropOpenAnim.stop()
        dropCloseAnim.stop()
        if (to === 1) dropOpenAnim.restart()
        else dropCloseAnim.restart()
    }

    onHandleHoveredChanged: {
        rippleAnim.restart()
        root.animateDome(root.handleHovered ? 1 : 0)
        root.animateDrop(root.handleHovered ? 1 : 0)
    }

    Rectangle {
        id: ripple
        x: root.winW / 2 - root.holeRadius
        y: root.holeY - root.holeRadius
        width: root.holeRadius * 2
        height: width
        radius: width / 2
        color: "transparent"
        border.width: Theme.glassBorderWidth
        border.color: Theme.glassRipple
        opacity: 0
    }

    ParallelAnimation {
        id: rippleAnim
        NumberAnimation {
            target: ripple
            property: "scale"
            from: 0.6
            to: 1.9
            duration: 480
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: ripple
            property: "opacity"
            from: 0.55
            to: 0
            duration: 480
            easing.type: Easing.OutCubic
        }
    }

    BlackHole {
        id: hole
        x: root.winW / 2 - diameter / 2
        y: root.holeY - diameter / 2
        diameter: 60
        open: true
    }

    // Cristal transparente por encima del agujero: una sola pieza que gira
    // sobre su centro con su propio `domeOpen`. No tiene input propio.
    VoidDome {
        id: dome
        x: root.winW / 2 - dome.domeRadius
        y: 0
        open: root.domeOpen
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: root.handleHovered = containsMouse
        onClicked: {
            if (!root.handleHovered) return
            rippleAnim.restart()
            HoloBridge.close()
            HoloWidgetBridge.close()
            WorkspaceBridge.close()
            DockPowerBridge.close()
            WallpaperBridge.requestVoid()
        }
    }
}
