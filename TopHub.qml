import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "."

// Hub anclado en la esquina SUPERIOR IZQUIERDA. En reposo es una gota pequeña
// pegada a ambos bordes; al acercar el mouse cae en diagonal y, al clic, se
// despliega como CUARTO de círculo (centro en 0,0) creciendo hacia abajo-derecha,
// o sea hacia el centro de la pantalla. No es un semicírculo centrado.
PanelWindow {
    id: root

    // La ventana y la mascara siguen siendo 360 (radio 180). El dibujo del
    // planeta es mas chico (300, radio 150) para dejar un anillo de 30 px
    // donde orbitan los widgets.
    readonly property int diameter: 360
    readonly property int radius: diameter / 2
    readonly property int planetDiameter: 300
    readonly property int planetRadius: planetDiameter / 2
    readonly property int collapsed: 44

    // Botones tipo Windows para la ventana activa. Se instancia aca porque
    // shell.qml esta protegido; la referencia mantiene vivo este PanelWindow.
    property var windowControls: WindowControls {}

    // Gota: en reposo el centro esta en (0,0), con un cuarto fuera de la
    // pantalla. Al acercar el mouse se desplaza en diagonal hasta (28,28).
    readonly property int dropRadius: 26
    readonly property int dropMaskRadius: 44
    readonly property real droppedCenter: 28
    property real drop: 0
    property bool handleHovered: false
    readonly property real handleCenterX: root.drop * root.droppedCenter
    readonly property real handleCenterY: root.drop * root.droppedCenter
    property bool expanded: false
    property string activePanel: ""

    // Un solo planeta: reveal 0 = boton de 52 px sobre el handle, 1 = cuarto
    // de 300 px en la esquina. El centro y la escala del disco se derivan de
    // este valor, asi que el boton parece inflarse hasta ser el planeta grande.
    property real reveal: root.expanded ? 1 : 0
    readonly property real planetStartScale: root.dropRadius * 2 / root.planetDiameter

    // El mask salta a grande al abrir, pero espera al repliegue para volver a
    // ser chico: asi el planeta puede achicarse sin quedar cortado.
    property bool maskExpanded: false
    property bool drumVisible: false

    Behavior on reveal {
        NumberAnimation { duration: 520; easing.type: Easing.OutCubic }
    }

    Timer {
        id: collapseMaskTimer
        interval: 540
        onTriggered: root.maskExpanded = false
    }

    Timer {
        id: drumDelayTimer
        interval: 180
        onTriggered: root.drumVisible = true
    }

    anchors.left: true
    anchors.top: true
    margins.left: 0
    margins.top: 0
    implicitWidth: root.radius
    implicitHeight: root.radius

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-hub"

    // Solo el cuarto de círculo recibe clics; el resto pasa a las ventanas de
    // abajo. Elipse de 360x360 con centro en (0,0): dentro de la ventana de
    // 180x180 solo se ve el cuadrante inferior derecho.
    mask: Region {
        shape: RegionShape.Ellipse
        item: maskItem
    }

    Item {
        id: maskItem
        x: root.maskExpanded ? -root.radius : root.handleCenterX - root.dropMaskRadius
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
            drumDelayTimer.restart()
        } else {
            root.drumVisible = false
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

    function rad(a) { return a * Math.PI / 180 }
    function btnX(a) { return Math.cos(rad(a)) * 130 - 19 }
    function btnY(a) { return Math.sin(rad(a)) * 130 - 19 }
    function originX(a) { return Math.cos(rad(a)) * 130 }
    function originY(a) { return Math.sin(rad(a)) * 130 }
    // Los paneles caen mas lejos y se clampan para no salirse por techo/izquierda.
    function destX(a) { return Math.max(130, Math.cos(rad(a)) * 260) }
    function destY(a) { return Math.max(130, Math.sin(rad(a)) * 260) }

    function toggle() {
        root.expanded = !root.expanded
        if (!root.expanded) root.activePanel = ""
    }

    function togglePanel(id) {
        root.activePanel = (root.activePanel === id) ? "" : id
    }

    // El estado de los cuatro widgets originales del tambor vive en HubWidgetState.
    // Los stores de stream y teclado solo sondean mientras su panel esta abierto.
    onActivePanelChanged: {
        HubWidgetState.streamOpen = (root.activePanel === "stream")
        HubWidgetState.keyboardOpen = (root.activePanel === "keyboard")
    }

    // Halo del boton, detras del planeta para no teñir su superficie. Se
    // desvanece junto con el handle mientras el disco toma su lugar.
    PlanetGlow {
        id: handleGlow
        x: root.handleCenterX - width / 2
        y: root.handleCenterY - height / 2
        diameter: root.dropRadius * 2
        spread: 18
        glowColor: Theme.sunGlow
        opacity: ((root.handleHovered || root.expanded) ? 1 : 0.72)
                 * (1 - Math.min(1, root.reveal * 2.5))

        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    // --- Cuarto de círculo expandido --------------------------------------
    // El cuarto de circulo es un cuarto de esfera solar: el Canvas dibuja
    // el Sol completo y la mascara deja ver solo el cuadrante inferior
    // derecho. Mascara, escala y animacion quedan intactas.
    Item {
        id: disc
        // El planeta nunca desaparece: en reposo es el boton de 52 px sobre
        // el handle y al expandir crece hasta el cuarto de 300 px.
        x: root.handleCenterX * (1 - root.reveal) - root.planetRadius
        y: root.handleCenterY * (1 - root.reveal) - root.planetRadius
        width: root.planetDiameter
        height: root.planetDiameter
        scale: root.planetStartScale + (1 - root.planetStartScale) * root.reveal

        // El aura va detras del planeta: nace en el limbo (radio 150) y se
        // apaga a los 180 px, justo en el borde de la mascara. Asi no se lee
        // como un anillo sobre la superficie sino como luz que se disuelve.
        PlanetGlow {
            anchors.centerIn: parent
            diameter: root.planetDiameter
            spread: root.radius - root.planetRadius
            glowColor: Theme.sunGlow
            opacity: (root.handleHovered || root.expanded) ? 1 : 0.72

            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        PlanetBody {
            anchors.fill: parent
            planet: "sun"
            diameter: root.planetDiameter
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: Theme.glassHairlineWidth
            border.color: Theme.sunCorona
        }

    }


    // --- Gota en la esquina ------------------------------------------------
    // Onda que se expande en el instante en que empieza a caer la gota.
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

    // Boton Sol: ya no dibuja su propia esfera. El unico PlanetBody vive en
    // `disc` y en reposo se ubica aca; este Item aporta el halo y el borde
    // mientras el planeta chico existe, y se desvanece al expandir.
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

    // Zona de hover fija: no acompaña a la gota, asi no se genera un loop de
    // entrada/salida mientras cae. El mask recorta el area real.
    MouseArea {
        x: 0
        y: 0
        width: 88
        height: 88
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: root.handleHovered = containsMouse
        onClicked: {
            // El Sol ya no despliega widgets: ahora quema el wallpaper actual
            // y revela el video de pradera soleada. La gota y el ripple siguen
            // igual; no se abre ningun panel ni menu.
            if (root.handleHovered) rippleAnim.restart()
            WallpaperBridge.requestSun()
        }
    }


    // Servicios atados a nueva-era: arrancan aca para no tocar shell.qml.
    // Cada script se detiene solo cuando muere este Quickshell.
    Component.onCompleted: {
        Quickshell.execDetached([
            "bash", "/home/aaronfailer/.config/quickshell-nueva-era/live-wallpaper.sh"
        ])
        // Floating + resize por borde, con restauracion al volver a default.
        Quickshell.execDetached([
            "bash", "/home/aaronfailer/.config/quickshell-nueva-era/window-mode.sh"
        ])
    }
}
