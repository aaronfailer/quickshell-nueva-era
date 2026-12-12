import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// Botones tipo Windows (cerrar / minimizar / maximizar / mover) para SOLO la
// ventana activa. La pildora es horizontal y se apoya 8 px dentro de la esquina
// superior derecha de esa ventana, con el mismo lenguaje de rieles, LEDs y
// scanline del reloj y el dock. Vive unicamente en este perfil: al volver a la
// config default este Quickshell muere y se va.
PanelWindow {
    id: root

    property var target: Hyprland.activeToplevel
    property string suppressedKey: ""
    property bool pillHovered: false

    // Arrastre: usamos la posicion GLOBAL del mouse (mapToGlobal) para que el
    // movimiento vaya 1:1. La pildora se queda fija durante el arrastre.
    property bool dragging: false
    property point dragLastGlobal: Qt.point(0, 0)
    property point dragStartGlobal: Qt.point(0, 0)
    property real dragAccumX: 0
    property real dragAccumY: 0
    property real dragTotalX: 0
    property real dragTotalY: 0
    property real dragStartX: 0
    property real dragStartY: 0
    property real dragStartW: 0
    property real dragStartH: 0

    // Iman de bordes: solo vive durante el arrastre. No es una opcion: aparece
    // siempre que la ventana se acerca a un borde y se desarma si se vence el
    // tiempo del aviso, para poder sacar la ventana sin resistencia.
    property string snapKey: ""
    property bool snapExpired: false
    property rect snapHintRect: Qt.rect(0, 0, 0, 0)
    property real snapTargetX: 0
    property real snapTargetY: 0
    property real snapTargetW: 0
    property real snapTargetH: 0
    property string pendingMoveAddr: ""
    property real pendingMoveX: 0
    property real pendingMoveY: 0

    readonly property var raw: root.target && root.target.lastIpcObject
        ? root.target.lastIpcObject : {}

    function rx() {
        if (root.raw.x !== undefined) return Number(root.raw.x)
        if (root.raw.at && root.raw.at.length > 0) return Number(root.raw.at[0])
        return 0
    }
    function ry() {
        if (root.raw.y !== undefined) return Number(root.raw.y)
        if (root.raw.at && root.raw.at.length > 1) return Number(root.raw.at[1])
        return 0
    }
    function rw() {
        if (root.raw.width !== undefined) return Number(root.raw.width)
        if (root.raw.size && root.raw.size.length > 0) return Number(root.raw.size[0])
        return 0
    }
    function rh() {
        if (root.raw.height !== undefined) return Number(root.raw.height)
        if (root.raw.size && root.raw.size.length > 1) return Number(root.raw.size[1])
        return 0
    }
    function clamp(v, lo, hi) { return Math.max(lo, Math.min(v, hi)) }
    function alphaOf(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color statusColor: CriticalState.level > 0
        ? CriticalState.alertColor : Theme.holoGreen

    readonly property int screenX: root.screen ? root.screen.x : 0
    readonly property int screenY: root.screen ? root.screen.y : 0
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080

    readonly property string cls: String(root.raw.initialClass || root.raw.class || "")
    readonly property bool ownPanel: /quickshell/i.test(root.cls)
    readonly property bool minimized: !!(root.raw.workspace
        && root.raw.workspace.name === "special:minimized")
    // 1 = maximizado, 2 = fullscreen real (ahi la pildora ni se muestra).
    readonly property bool maximized: Number(root.raw.fullscreen || 0) === 1
    readonly property bool suppressed: root.suppressedKey !== ""
        && root.suppressedKey === DockActions.keyOf(root.target)
    readonly property bool showControls: root.target !== null
        && root.raw.mapped !== false
        && !root.ownPanel
        && !root.minimized
        // 1 = maximizado (queremos los controles a mano), 2 = fullscreen real.
        && Number(root.raw.fullscreen || 0) !== 2
        && root.rw() >= 220
        && !root.suppressed

    // Horizontal: 144 x 40. Por defecto queda 8 px dentro de la esquina
    // superior derecha de la ventana activa; la flecha la saca 48 px arriba.
    readonly property int pillWidth: 144
    readonly property int pillHeight: 40
    readonly property int pillInset: 8
    readonly property int arrowZone: 22
    readonly property int panelWidth: root.pillWidth + root.arrowZone

    // Estado global de la pildora mientras viva el perfil: no depende de la
    // ventana activa. Al recargar Quickshell vuelve a empezar adentro.
    property bool pillOutside: false
    readonly property bool canPlaceOutside: root.ry()
        >= root.screenY + root.pillHeight + root.pillInset + 4
    readonly property bool effectiveOutside: root.pillOutside && root.canPlaceOutside

    readonly property int pillX: Math.max(root.screenX + root.arrowZone + 4, Math.min(
        Math.round(root.rx()) + root.rw() - root.pillWidth - root.pillInset,
        root.screenX + root.screenW - root.pillWidth - 4))
    readonly property int pillY: Math.max(root.screenY + 4, Math.min(
        root.effectiveOutside
            ? Math.round(root.ry()) - root.pillHeight - root.pillInset
            : Math.round(root.ry()) + root.pillInset,
        root.screenY + root.screenH - root.pillHeight - 4))

    // Si la ventana se pega arriba y ya no cabe la pildora afuera, se vuelve a
    // meter para no tapar contenido; el cambio queda aplicado a todas partes.
    onCanPlaceOutsideChanged: {
        if (!root.canPlaceOutside && root.pillOutside) root.pillOutside = false
    }

    anchors.left: true
    anchors.top: true
    margins.left: root.pillX - root.arrowZone
    margins.top: root.pillY
    implicitWidth: root.panelWidth
    implicitHeight: root.pillHeight
    visible: root.showControls

    color: "transparent"
    focusable: false
    aboveWindows: true
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-window-controls"

    function suppressActive() {
        root.suppressedKey = DockActions.keyOf(root.target)
        clearSuppress.restart()
    }

    function minimizeWindow() {
        root.suppressActive()
        DockActions.minimize(root.target)
    }

    function maximizeWindow() {
        const addr = DockActions.dispatchAddress(root.target)
        const fs = Number(root.raw.fullscreen || 0)
        if (fs === 2) {
            // Fullscreen real: el toggle de maximizado no lo saca.
            Hyprland.dispatch('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset", window = "'
                + addr + '" })')
        } else {
            // Que decida Hyprland: lastIpcObject puede venir atrasado y antes
            // mandabamos siempre "set", asi que la ventana nunca achicaba.
            // El toggle restaura la geometria anterior al desmaximizar.
            Hyprland.dispatch('hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = "'
                + addr + '" })')
        }
        // Refrescar en el proximo frame para que el glifo cambie ya mismo.
        Qt.callLater(function() { Hyprland.refreshToplevels() })
    }

    function closeWindow() {
        root.suppressActive()
        Hyprland.dispatch('hl.dsp.window.close({ window = "'
            + DockActions.dispatchAddress(root.target) + '" })')
    }

    // Mover: tanto el cuerpo de la pildora como el boton ✥ son tiradores.
    function beginMove(globalPoint) {
        if (root.dragging || !root.target) return
        // La posicion IPC puede estar atrasada si la ventana se movio recien.
        Hyprland.refreshToplevels()
        root.dragLastGlobal = globalPoint
        root.dragStartGlobal = globalPoint
        root.dragAccumX = 0
        root.dragAccumY = 0
        root.dragTotalX = 0
        root.dragTotalY = 0
        root.dragStartX = root.rx()
        root.dragStartY = root.ry()
        root.dragStartW = root.rw()
        root.dragStartH = root.rh()
        root.snapKey = ""
        root.snapExpired = false
        root.snapHintRect = Qt.rect(0, 0, 0, 0)
        snapTimer.stop()

        const fs = Number(root.raw.fullscreen || 0)
        if (fs !== 0) {
            // Si esta maximizada/fullscreen, primero la sacamos de ese estado.
            Hyprland.dispatch('hl.dsp.window.fullscreen({ mode = "'
                + (fs === 2 ? "fullscreen" : "maximized")
                + '", action = "unset", window = "'
                + DockActions.dispatchAddress(root.target) + '" })')
        }
        Hyprland.dispatch('hl.dsp.window.float({ action = "enable", window = "'
            + DockActions.dispatchAddress(root.target) + '" })')
        Hyprland.refreshToplevels()
        root.dragging = true
    }

    function updateMove(globalPoint) {
        if (!root.dragging || !root.target) return
        root.dragAccumX += globalPoint.x - root.dragLastGlobal.x
        root.dragAccumY += globalPoint.y - root.dragLastGlobal.y
        root.dragLastGlobal = globalPoint
        root.dragTotalX = globalPoint.x - root.dragStartGlobal.x
        root.dragTotalY = globalPoint.y - root.dragStartGlobal.y

        const ix = Math.round(root.dragAccumX)
        const iy = Math.round(root.dragAccumY)
        if (ix !== 0 || iy !== 0) {
            root.dragAccumX -= ix
            root.dragAccumY -= iy
            Hyprland.dispatch('hl.dsp.window.move({ window = "'
                + DockActions.dispatchAddress(root.target)
                + '", x = ' + ix + ', y = ' + iy + ', relative = true })')
        }
        root.detectSnap()
    }

    // Un borde: aviso limitado al tramo de la ventana; al soltar conserva el
    // tamaño y se clampa a ese borde. Esquina: aviso de 1/4 y resize al soltar.
    function computeSnap(kind, corner, px, py, pw, ph) {
        const m = 8
        const sx = root.screenX
        const sy = root.screenY
        const sw = root.screenW
        const sh = root.screenH
        const strip = 6

        if (corner !== "") {
            const hw = sw / 2
            const hh = sh / 2
            const right = corner.charAt(1) === "r"
            const bottom = corner.charAt(0) === "b"
            root.snapTargetX = sx + (right ? hw : 0) + m
            root.snapTargetY = sy + (bottom ? hh : 0) + m
            root.snapTargetW = hw - 2 * m
            root.snapTargetH = hh - 2 * m
            root.snapHintRect = Qt.rect(root.snapTargetX, root.snapTargetY,
                root.snapTargetW, root.snapTargetH)
            return
        }

        root.snapTargetW = pw
        root.snapTargetH = ph
        if (kind === "left") {
            root.snapTargetX = sx + m
            root.snapTargetY = root.clamp(py, sy + m, sy + sh - ph - m)
            root.snapHintRect = Qt.rect(sx, root.clamp(py, sy, sy + sh - ph), strip, ph)
        } else if (kind === "right") {
            root.snapTargetX = sx + sw - pw - m
            root.snapTargetY = root.clamp(py, sy + m, sy + sh - ph - m)
            root.snapHintRect = Qt.rect(sx + sw - strip,
                root.clamp(py, sy, sy + sh - ph), strip, ph)
        } else if (kind === "top") {
            root.snapTargetX = root.clamp(px, sx + m, sx + sw - pw - m)
            root.snapTargetY = sy + m
            root.snapHintRect = Qt.rect(root.clamp(px, sx, sx + sw - pw), sy, pw, strip)
        } else if (kind === "bottom") {
            root.snapTargetX = root.clamp(px, sx + m, sx + sw - pw - m)
            root.snapTargetY = sy + sh - ph - m
            root.snapHintRect = Qt.rect(root.clamp(px, sx, sx + sw - pw),
                sy + sh - strip, pw, strip)
        }
    }

    // Trabajamos con el rect PROYECTADO desde el inicio del drag, no con
    // lastIpcObject: ese dato se actualiza tarde y el iman quedaria atrasado.
    function detectSnap() {
        if (root.snapExpired || !root.target) return
        const px = root.dragStartX + root.dragTotalX
        const py = root.dragStartY + root.dragTotalY
        const pw = root.dragStartW
        const ph = root.dragStartH
        const t = 40
        const L = Math.abs(px - root.screenX) <= t
        const R = Math.abs(px + pw - (root.screenX + root.screenW)) <= t
        const T = Math.abs(py - root.screenY) <= t
        const B = Math.abs(py + ph - (root.screenY + root.screenH)) <= t

        let kind = ""
        let corner = ""
        if (T && L) { kind = "corner"; corner = "tl" }
        else if (T && R) { kind = "corner"; corner = "tr" }
        else if (B && L) { kind = "corner"; corner = "bl" }
        else if (B && R) { kind = "corner"; corner = "br" }
        else if (T) kind = "top"
        else if (B) kind = "bottom"
        else if (L) kind = "left"
        else if (R) kind = "right"

        const key = corner !== "" ? corner : kind
        if (key === root.snapKey) return
        root.snapKey = key
        if (key === "") {
            root.snapHintRect = Qt.rect(0, 0, 0, 0)
            snapTimer.stop()
            return
        }
        root.computeSnap(kind, corner, px, py, pw, ph)
        snapTimer.restart()
    }

    function finishMove() {
        if (!root.dragging) return
        root.dragging = false

        if (root.snapKey !== "" && !root.snapExpired && root.target) {
            const addr = DockActions.dispatchAddress(root.target)
            // Primero resize: Hyprland recentra la ventana al cambiar el tamano.
            // Despues move: asi la esquina final queda exacta.
            // Las claves de esquina son de dos caracteres (tl/tr/bl/br).
            if (root.snapKey.length === 2) {
                Hyprland.dispatch('hl.dsp.window.resize({ window = "' + addr
                    + '", x = ' + Math.round(root.snapTargetW)
                    + ', y = ' + Math.round(root.snapTargetH) + ' })')
            }
            // Hyprland ignora el move si llega en el mismo frame que el resize.
            pendingMoveAddr = addr
            pendingMoveX = Math.round(root.snapTargetX)
            pendingMoveY = Math.round(root.snapTargetY)
            applyMove.restart()
        }
        root.snapKey = ""
        root.snapHintRect = Qt.rect(0, 0, 0, 0)
        snapTimer.stop()
        Hyprland.refreshToplevels()
    }

    Timer {
        id: applyMove
        interval: 90
        onTriggered: {
            if (root.pendingMoveAddr === "") return
            Hyprland.dispatch('hl.dsp.window.move({ window = "'
                + root.pendingMoveAddr + '", x = ' + Math.round(root.pendingMoveX)
                + ', y = ' + Math.round(root.pendingMoveY) + ' })')
            root.pendingMoveAddr = ""
            Hyprland.refreshToplevels()
        }
    }

    Timer {
        id: snapTimer
        interval: 1800
        onTriggered: {
            root.snapExpired = true
            root.snapKey = ""
            root.snapHintRect = Qt.rect(0, 0, 0, 0)
        }
    }

    // lastIpcObject no se actualiza solo ante fullscreen o move/resize.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const name = event.name || ""
            if (name === "fullscreen" || name === "activewindow"
                || name === "movewindow" || name === "resizewindow"
                || name === "windowtitle" || name === "workspace") {
                Hyprland.refreshToplevels()
            }
        }
    }

    onTargetChanged: Hyprland.refreshToplevels()

    Timer {
        id: clearSuppress
        interval: 700
        onTriggered: root.suppressedKey = ""
    }

    // El aviso se publica aca y ScreenDocks lo instancia como panel de primer
    // nivel: un PanelWindow dentro de otro no se registra como capa propia.
    Binding { target: SnapState; property: "hintRect"; value: root.snapHintRect }
    Binding { target: SnapState; property: "corner"; value: root.snapKey.length === 2 }
    Binding {
        target: SnapState
        property: "active"
        value: root.dragging && root.snapKey !== "" && !root.snapExpired
    }

    // Flecha flotante: ↑ saca la pildora arriba del borde, ↓ la vuelve a
    // meter. Figura gris rellena, con borde y sombra grabada, sin fondo.
    Item {
        id: toggleArrow
        x: 0
        y: 0
        width: root.arrowZone
        height: root.pillHeight

        Canvas {
            id: arrowCanvas
            anchors.centerIn: parent
            width: 14
            height: 18
            opacity: arrowArea.containsMouse ? 1 : 0.9

            Connections {
                target: root
                function onPillOutsideChanged() { arrowCanvas.requestPaint() }
                function onCanPlaceOutsideChanged() { arrowCanvas.requestPaint() }
            }

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                const up = !root.effectiveOutside

                // Una sola figura cerrada: punta, hombros, asta y base.
                const arrowPath = function(dx, dy) {
                    ctx.beginPath()
                    if (up) {
                        ctx.moveTo(7 + dx, 1 + dy)
                        ctx.lineTo(13 + dx, 8 + dy)
                        ctx.lineTo(10 + dx, 8 + dy)
                        ctx.lineTo(10 + dx, 17 + dy)
                        ctx.lineTo(4 + dx, 17 + dy)
                        ctx.lineTo(4 + dx, 8 + dy)
                        ctx.lineTo(1 + dx, 8 + dy)
                    } else {
                        ctx.moveTo(7 + dx, 17 + dy)
                        ctx.lineTo(13 + dx, 10 + dy)
                        ctx.lineTo(10 + dx, 10 + dy)
                        ctx.lineTo(10 + dx, 1 + dy)
                        ctx.lineTo(4 + dx, 1 + dy)
                        ctx.lineTo(4 + dx, 10 + dy)
                        ctx.lineTo(1 + dx, 10 + dy)
                    }
                    ctx.closePath()
                }

                arrowPath(0.8, 1)
                ctx.fillStyle = Theme.bezelShadow
                ctx.fill()

                arrowPath(0, 0)
                ctx.fillStyle = Theme.mix(Theme.bezelEdge,
                    Theme.bezelBody, 0.35)
                ctx.fill()
                ctx.lineWidth = 1
                ctx.lineJoin = "round"
                ctx.strokeStyle = Theme.bezelBody
                ctx.stroke()
            }
            Component.onCompleted: requestPaint()

            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        MouseArea {
            id: arrowArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pillOutside = !root.pillOutside
        }
    }

    // Luz de estado del chasis: verde en reposo, ambar en Sol, rojo en Void.
    Rectangle {
        id: halo
        anchors.fill: pill
        anchors.margins: -5
        radius: root.pillHeight / 2 + 5
        color: root.alphaOf(root.statusColor,
            0.04 + 0.16 * CriticalState.level * (CriticalState.pulse ? 1 : 0.35))
        border.width: 1
        border.color: root.alphaOf(root.statusColor,
            0.06 + 0.26 * CriticalState.level)
        visible: CriticalState.level > 0 || root.pillHovered

        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }
    }

    Rectangle {
        id: pill
        x: root.arrowZone
        y: 0
        width: root.pillWidth
        height: root.pillHeight
        radius: root.pillHeight / 2
        color: Theme.bezelEdge
        border.width: Theme.glassBorderWidth
        border.color: root.pillHovered ? Theme.bezelHighlight : Theme.bezelBody

        Behavior on border.color { ColorAnimation { duration: 180 } }

        // Chasis metalico macizo: aluminio cepillado con junta oscura, sin
        // pantalla, sin rieles y sin scanline.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: root.pillHeight / 2 - 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.panelSteelHi }
                GradientStop { position: 0.46; color: Theme.bezelBody }
                GradientStop { position: 1.0; color: Theme.panelSteelLo }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: root.pillHeight / 2 - 4
            color: "transparent"
            border.width: 1
            border.color: Theme.bezelGasket
        }

        // Unico guiño luminoso: una tira de estado incrustada, no una pantalla.
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 5
            width: root.pillWidth - 40
            height: 2
            radius: 1
            color: root.alphaOf(root.statusColor,
                0.30 + 0.65 * CriticalState.level
                    * (CriticalState.pulse ? 1 : 0.45))
            Behavior on color { ColorAnimation { duration: 180 } }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.dragging ? Qt.SizeAllCursor : Qt.PointingHandCursor
            onContainsMouseChanged: root.pillHovered = containsMouse
            onPressed: {
                if (mouse.button === Qt.LeftButton) {
                    root.beginMove(mapToGlobal(Qt.point(mouse.x, mouse.y)))
                    mouse.accepted = true
                }
            }
            onPositionChanged: {
                if (root.dragging && (mouse.buttons & Qt.LeftButton))
                    root.updateMove(mapToGlobal(Qt.point(mouse.x, mouse.y)))
            }
            onReleased: {
                if (root.dragging) root.finishMove()
            }
        }
    }

    Row {
        anchors.centerIn: pill
        spacing: 8

        Repeater {
            model: [
                { glyph: "×", action: "closeWindow", color: Theme.holoRed,
                  tip: "Cerrar" },
                { glyph: "−", action: "minimizeWindow", color: Theme.accentBlue,
                  tip: "Minimizar" },
                { glyph: root.maximized ? "🗗" : "□", action: "maximizeWindow",
                  color: Theme.controlPurple,
                  tip: root.maximized ? "Restaurar" : "Maximizar" },
                { glyph: "✥", action: "startMove", color: Theme.accentOrange,
                  tip: "Mover", handle: true }
            ]

            Item {
                width: 26
                height: 26
                property bool hovered: btnArea.containsMouse
                property bool pressed: btnArea.pressed

                // Cascara negra del interruptor: el boton parece entrar en el
                // chasis en vez de flotar sobre una superficie luminosa.
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.bezelGasket
                    border.width: 1
                    border.color: hovered ? Theme.bezelHighlight : Theme.bezelEdge

                    Behavior on border.color { ColorAnimation { duration: 120 } }
                }

                // Tapa esmaltada con bisel: brillo arriba, color a mitad y
                // sombra abajo. Al presionar baja 1 px y se oscurece.
                Rectangle {
                    width: 20
                    height: 20
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: pressed ? 1 : 0
                    radius: width / 2
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Theme.mix(modelData.color, Theme.glassRipple,
                                pressed ? 0.12 : 0.45)
                        }
                        GradientStop { position: 0.5; color: modelData.color }
                        GradientStop {
                            position: 1.0
                            color: Theme.mix(modelData.color, Theme.bezelEdge,
                                pressed ? 0.55 : 0.68)
                        }
                    }
                    border.width: 1
                    border.color: Theme.mix(modelData.color, Theme.glassRipple,
                        hovered ? 0.42 : 0.24)

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 2
                        width: 8
                        height: 4
                        radius: 2
                        color: Theme.glassRipple
                        opacity: pressed ? 0.12 : (hovered ? 0.40 : 0.28)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: pressed ? 1 : 0
                    text: modelData.glyph
                    font.family: Theme.fontIcons
                    font.pixelSize: 13
                    font.weight: Theme.fontWeightBold
                    color: Theme.textPrimary
                    style: Text.Raised
                    styleColor: Theme.bezelShadow
                }

                MouseArea {
                    id: btnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: modelData.handle || root.dragging
                        ? Qt.SizeAllCursor : Qt.PointingHandCursor
                    onPressed: {
                        if (mouse.button !== Qt.LeftButton) return
                        if (modelData.handle) {
                            root.beginMove(mapToGlobal(Qt.point(mouse.x, mouse.y)))
                            mouse.accepted = true
                        } else {
                            mouse.accepted = true
                        }
                    }
                    onPositionChanged: {
                        if (modelData.handle && root.dragging
                            && (mouse.buttons & Qt.LeftButton))
                            root.updateMove(mapToGlobal(Qt.point(mouse.x, mouse.y)))
                    }
                    onReleased: {
                        if (modelData.handle && root.dragging) root.finishMove()
                    }
                    onClicked: {
                        if (!modelData.handle) root[modelData.action]()
                    }
                }
            }
        }
    }
}
