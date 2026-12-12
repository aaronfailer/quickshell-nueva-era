import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "."

// Espejo del hub de la esquina superior izquierda, anclado en la SUPERIOR
// DERECHA. En reposo es una gota pegada a ambos bordes; al acercar el mouse
// cae en diagonal hacia abajo-izquierda y, al clic, se despliega como CUARTO
// de círculo (centro en el borde derecho, y=0) creciendo hacia el centro de la
// pantalla. No tiene botones interiores: el clic abre/cierra el menu radial de
// aplicaciones. El estado expandido sigue a MenuBridge.menuOpen, asi que el
// hub se retrae solo cuando el menu se cierra con Escape o clic fuera.
PanelWindow {
    id: root

    // Mascara y ventana de 360 (radio 180); dibujo lunar de 300 (radio 150).
    readonly property int diameter: 360
    readonly property int radius: diameter / 2
    readonly property int planetDiameter: 300
    readonly property int planetRadius: planetDiameter / 2
    readonly property int collapsed: 44

    readonly property int dropRadius: 26
    readonly property int dropMaskRadius: 44
    readonly property real droppedCenter: 28
    property real drop: 0
    property bool handleHovered: false

    // El centro de la gota nace en (radius, 0) = esquina superior derecha y
    // cae hasta (radius-28, 28), hacia el centro de la pantalla.
    readonly property real handleCenterX: root.radius - root.drop * root.droppedCenter
    readonly property real handleCenterY: root.drop * root.droppedCenter

    // La Luna ya no sigue al menu: conserva su animacion de gota/hover, pero
    // el menu de aplicaciones se abre desde el boton del deck.
    readonly property bool expanded: false

    // Espejo del hub izquierdo: un solo planeta que crece desde el boton
    // hasta el cuarto lunar. El mask espera al repliegue para achicarse.
    property real reveal: root.expanded ? 1 : 0
    readonly property real planetStartScale: root.dropRadius * 2 / root.planetDiameter
    property bool maskExpanded: false

    Behavior on reveal {
        NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
    }

    Timer {
        id: collapseMaskTimer
        interval: 540
        onTriggered: root.maskExpanded = false
    }

    anchors.right: true
    anchors.top: true
    margins.right: 0
    margins.top: 0
    implicitWidth: root.radius
    implicitHeight: root.radius

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-top-right-hub"

    // Solo el cuarto de círculo recibe clics. Elipse de 360x360 con centro en
    // (radius, 0): dentro de la ventana de 180x180 solo se ve el cuadrante
    // inferior izquierdo.
    mask: Region {
        shape: RegionShape.Ellipse
        item: maskItem
    }

    Item {
        id: maskItem
        x: root.maskExpanded ? 0 : root.handleCenterX - root.dropMaskRadius
        y: root.maskExpanded ? -root.radius : root.handleCenterY - root.dropMaskRadius
        width: root.maskExpanded ? root.diameter : root.dropMaskRadius * 2
        height: width
    }

    NumberAnimation {
        id: dropAnim
        target: root
        property: "drop"
        duration: 300
        easing.type: Easing.OutBack
    }

    function animateDrop(to) {
        dropAnim.to = to
        dropAnim.restart()
    }

    onHandleHoveredChanged: {
        if (root.handleHovered) rippleAnim.restart()
        if (!root.expanded) root.animateDrop(root.handleHovered ? 1 : 0)
    }

    onExpandedChanged: {
        root.animateDrop((root.expanded || root.handleHovered) ? 1 : 0)
        if (root.expanded) {
            collapseMaskTimer.stop()
            root.maskExpanded = true
        } else {
            collapseMaskTimer.restart()
        }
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
            from: 0.65
            to: 0
            duration: 480
            easing.type: Easing.OutCubic
        }
    }

    // Halo del boton detras del planeta, espejo del hub izquierdo.
    PlanetGlow {
        id: handleGlow
        x: root.handleCenterX - width / 2
        y: root.handleCenterY - height / 2
        diameter: root.dropRadius * 2
        spread: 18
        glowColor: Theme.moonGlow
        opacity: ((root.handleHovered || root.expanded) ? 1 : 0.72)
                 * (1 - Math.min(1, root.reveal * 2.5))

        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    // --- Cuarto de circulo expandido --------------------------------------
    // Espejo del hub izquierdo: un cuarto de esfera lunar con centro en el
    // borde derecho. Canvas dibuja la Luna completa y la mascara recorta el
    // cuadrante inferior izquierdo. Mascara y animacion quedan intactas.
    Item {
        id: disc
        x: root.handleCenterX + (root.radius - root.handleCenterX) * root.reveal
           - root.planetRadius
        y: root.handleCenterY * (1 - root.reveal) - root.planetRadius
        width: root.planetDiameter
        height: root.planetDiameter
        scale: root.planetStartScale + (1 - root.planetStartScale) * root.reveal

        // Aura blanca detras de la Luna: muere en los 180 px de la mascara.
        PlanetGlow {
            anchors.centerIn: parent
            diameter: root.planetDiameter
            spread: root.radius - root.planetRadius
            glowColor: Theme.moonGlow
            opacity: (root.handleHovered || root.expanded) ? 1 : 0.72

            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        PlanetBody {
            anchors.fill: parent
            planet: "moon"
            diameter: root.planetDiameter
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: Theme.glassHairlineWidth
            border.color: Theme.moonAtmosphere
        }

    }

    // Sin botones interiores: solo la esfera Luna, igual que el hub izquierdo
    // pero en espejo.
    Rectangle {
        id: ripple
        x: root.handleCenterX - root.dropRadius
        y: root.handleCenterY - root.dropRadius
        width: root.dropRadius * 2
        height: width
        radius: width / 2
        color: "transparent"
        border.width: Theme.glassBorderWidth
        border.color: Theme.glassRipple
        opacity: 0
    }

    // Boton Luna: ya no dibuja su propia esfera. El unico PlanetBody vive en
    // `disc` y se desplaza desde aca hasta el cuarto expandido.
    Item {
        id: handle
        x: root.handleCenterX - width / 2
        y: root.handleCenterY - height / 2
        width: root.dropRadius * 2
        height: root.dropRadius * 2
        opacity: 1 - Math.min(1, root.reveal * 2.5)

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: Theme.glassBorderWidth
            border.color: root.handleHovered || root.expanded
                ? Theme.glassBorderActive : Theme.glassBorder

            Behavior on border.color { ColorAnimation { duration: 180 } }
        }
    }

    MultiEffect {
        source: handle
        anchors.fill: handle
        visible: (root.handleHovered || root.expanded) && handle.opacity > 0.05
        brightness: 0.12
        blurEnabled: true
        blur: 0.3
        blurMax: 16
    }

    // Zona de hover fija en la esquina: no acompaña a la gota, asi no se
    // genera un loop entrada/salida mientras cae. El mask recorta el area real.
    MouseArea {
        x: root.radius - 88
        y: 0
        width: 88
        height: 88
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: root.handleHovered = containsMouse
        onClicked: {
            // La Luna ya no abre el menu: ahora eclipsa el wallpaper actual y
            // revela el video de pradera nocturna. Gota, halo y ripple intactos.
            if (root.handleHovered) rippleAnim.restart()
            WallpaperBridge.requestMoon()
        }
    }
}
