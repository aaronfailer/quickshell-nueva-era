import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "."

// Dock centrado en el borde inferior de una pantalla. Es una media capsula
// apoyada en el borde: arranca como media luna circular y, a medida que se
// abren aplicaciones, crece solo en ancho, aplanando el tramo recto del tope
// mientras las puntas conservan su radio. Un icono por clase (app), con todas
// sus ventanas agrupadas. El foco se detecta con Hyprland.activeToplevel.
PanelWindow {
    id: root

    readonly property int iconSize: 26
    readonly property int spacing: 8
    readonly property int pad: 8
    // Radio fijo de las puntas. La pantalla ya no crece con las apps: queda en
    // su media luna minima y solo guarda los dos botones del deck.
    readonly property int domeRadius: 48
    // El riel y el marco conservan su forma. La ventana gana dos bandas
    // invisibles: iconos proyectados sobre el riel y chips sobre los iconos.
    readonly property int chipBand: 32
    readonly property int iconBand: 34
    // Los iconos bajan hasta 8 px sobre el riel (con el mismo hueco que los
    // widgets respecto de la barra superior). Con dockHeight=152 esto deja la
    // fila en y=1039..1065 y el riel en y=1073.
    readonly property int iconY: chipBand + 75
    readonly property int iconRowY: root.iconY + 4
    readonly property int baseHeight: domeRadius + 38
    readonly property int chipSize: 20
    readonly property int chipSpacing: 5

    property var apps: []
    property bool hovering: false
    property int hoveredIndex: -1

    readonly property var hoveredApp: (root.hovering && root.hoveredIndex >= 0
        && root.hoveredIndex < root.apps.length) ? root.apps[root.hoveredIndex] : null
    readonly property int hoveredWindowCount: hoveredApp ? hoveredApp.windows.length : 0
    readonly property int hoveredIconX: root.hoveredIndex >= 0
        ? root.appRowX + root.pad
          + root.hoveredIndex * (root.iconSize + root.appSpacing)
          + root.iconSize / 2
        : root.surfaceWidth / 2

    // Mientras los chips de ventanas esten desplegados, los minicírculos de
    // apps en segundo plano se hunden hacia el fondo (ver DockTray.qml).
    property bool chipsShown: root.hoveredWindowCount > 1 && root.spread > 0.02
    onChipsShownChanged: TrayBridge.chipsActive = root.chipsShown

    // Burst de los chips: 0 = todos juntos en el centro, 1 = alineados.
    property real spread: 0
    readonly property real spreadT: Math.max(0, Math.min(1, root.spread))
    readonly property real chipStretch: Math.sin(root.spreadT * Math.PI) * 6

    // El cierre se decide con la posicion REAL del cursor (Hyprland), no con
    // eventos hover de Qt: esos son espurios al recrearse los delegates o al
    // cambiar el visible del overlay, y cerraban los chips con el mouse quieto.
    property int cursorX: -1
    property int cursorY: -1
    // Solo se permite cerrar despues de que Hyprland haya visto el cursor
    // FUERA del dock al menos una vez desde que se abrio el overlay.
    property bool cursorSawOutside: false
    property bool cursorLastInside: false
    readonly property bool cursorKnown: root.cursorX >= 0 && root.cursorY >= 0
    // PanelWindow no expone x/y: la posicion global se deriva de los margenes.
    readonly property int dockGlobalX: root.sideMargin + root.windowOffsetX
    readonly property int dockGlobalY: (root.screen ? root.screen.height : 1080)
        - root.dockHeight
    readonly property bool cursorInsideDock: root.cursorKnown
        && root.cursorX >= root.dockGlobalX
        && root.cursorX <= root.dockGlobalX + root.windowWidth
        && root.cursorY >= root.dockGlobalY
        && root.cursorY <= root.dockGlobalY + root.dockHeight

    // spreadTarget evita reiniciar la animacion en cada confirmacion.
    property real spreadTarget: 0

    // Mientras el overlay este vivo, la franja de chips tambien recibe
    // eventos: es lo que permite apuntar y clickear los minicirculos.
    readonly property bool overlayInputActive: root.hovering || root.spread > 0.001

    // Memoria de cual ventana de cada app tuvo el foco por ultima vez, para
    // saber cual restaurar cuando la app esta minimizada.
    property var lastFocusedByClass: ({ })

    // Al minimizar, Hyprland mueve la ventana a special:minimized y se pierde
    // su workspace original. Guardamos ese workspace por direccion para que el
    // segundo clic restaure solo lo que estaba en el workspace activo, sin
    // mirar el foco.
    property var homeWsByAddress: ({ })

    // La fila de apps queda anclada al borde izquierdo del visor y crece hacia
    // la izquierda. El espaciado se comprime para no invadir los 640 px del
    // riel cuando hay muchas aplicaciones.
    readonly property int appGap: 12
    readonly property int visorLeft: root.windowOffsetX + root.domeOffset
    readonly property int visorRight: root.visorLeft + root.domeWidth
    readonly property int appSpace: Math.max(root.pad,
        root.visorLeft - root.appGap - root.pad)
    readonly property int appSpacing: root.apps.length > 1
        ? Math.max(2, Math.min(root.spacing, Math.floor(
            (root.appSpace - root.pad * 2
                - root.apps.length * root.iconSize)
                / (root.apps.length - 1))))
        : root.spacing
    readonly property int appRowWidth: root.apps.length > 0
        ? root.pad * 2 + root.apps.length * root.iconSize
          + Math.max(0, root.apps.length - 1) * root.appSpacing
        : root.iconSize + root.pad * 2
    readonly property int appRowX: root.visorLeft - root.appGap
        - root.appRowWidth
    readonly property int rowWidth: root.appRowWidth + root.appGap
        + root.domeWidth

    // La pantalla queda fija en su media luna minima: los iconos salieron de
    // ella y ahora cuelgan sobre el riel.
    readonly property int domeWidth: root.domeRadius * 2

    // El marco blanco es la MISMA capsula del domo expandida 6 px: crece con
    // domeWidth y sigue su curva, sin rectangulo ni radios propios.
    readonly property int bezelMargin: 6

    // Con muchas ventanas la fila de chips puede ser mas ancha que el domo:
    // la ventana crece y el domo se recentra con domeOffset (la mask tambien).
    // Se reserva el margen del marco para que nunca se corte. La capacidad
    // sigue fija en 390 px para los casos normales: si creciera con el hover,
    // el sideMargin se animaria y el mouse entraria/saliria en forma de loop.
    readonly property int windowWidth: Math.max(
        root.domeWidth + root.bezelMargin * 2, 390)
    readonly property int domeOffset: Math.floor(
        (root.windowWidth - root.domeWidth) / 2)
    // La superficie se ensancha para que el riel sea parte del marco, sin
    // agrandar la zona interactiva (windowWidth sigue siendo la del dock).
    readonly property int surfaceWidth: Math.max(root.windowWidth, 640, root.rowWidth)
    readonly property int windowOffsetX: Math.floor(
        (root.surfaceWidth - root.windowWidth) / 2)
    readonly property int frameX: root.windowOffsetX + root.domeOffset
        - root.bezelMargin

    // PanelWindow no tiene ancla horizontalCenter: se centra con margenes
    // laterales iguales. Al cambiar el ancho, el Behavior anima el crecimiento.
    property int dockHeight: root.baseHeight + root.iconBand + root.chipBand
    property int sideMargin: Math.max(0, Math.floor(
        ((root.screen ? root.screen.width : 1920) - root.surfaceWidth) / 2))

    readonly property int iconBandGlobalY: root.dockGlobalY + root.iconRowY

    // DockTray necesita la misma geometria para ubicar los SNI justo a la
    // derecha del visor, en la misma banda de los iconos de apps.
    function publishLayout() {
        TrayBridge.barLeft = root.sideMargin
        TrayBridge.barWidth = root.surfaceWidth
        TrayBridge.iconBandY = root.iconBandGlobalY
        TrayBridge.iconSize = root.iconSize
        TrayBridge.iconSpacing = root.spacing
        TrayBridge.visorLeft = root.sideMargin + root.visorLeft
        TrayBridge.visorRight = root.sideMargin + root.visorRight
        TrayBridge.sniOriginX = TrayBridge.visorRight + root.appGap
    }

    Connections {
        target: root
        function onDockGlobalXChanged() { root.publishLayout() }
        function onDockGlobalYChanged() { root.publishLayout() }
        function onSurfaceWidthChanged() { root.publishLayout() }
        function onDockHeightChanged() { root.publishLayout() }
        function onWindowOffsetXChanged() { root.publishLayout() }
        function onDomeOffsetChanged() { root.publishLayout() }
    }

    anchors.left: true
    anchors.right: true
    anchors.bottom: true

    margins.left: root.sideMargin
    margins.right: root.sideMargin
    margins.bottom: 0

    implicitHeight: root.dockHeight
    color: "transparent"
    focusable: false
    aboveWindows: true
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-dock"

    // La capsula del deck sigue siendo la misma media luna de siempre, ahora
    // fija. Encima del riel se abren dos franjas: iconos proyectados y chips.
    // Lo demas de la ventana pasa los clics.
    mask: Region {
        Region {
            x: root.windowOffsetX + root.domeOffset
            y: root.dockHeight - root.domeRadius
            width: root.domeRadius * 2
            height: root.domeRadius * 2
            shape: RegionShape.Ellipse
            intersection: Intersection.Combine
        }
        Region {
            x: root.windowOffsetX + root.domeOffset + root.domeWidth - root.domeRadius * 2
            y: root.dockHeight - root.domeRadius
            width: root.domeRadius * 2
            height: root.domeRadius * 2
            shape: RegionShape.Ellipse
            intersection: Intersection.Combine
        }
        Region {
            x: root.windowOffsetX + root.domeOffset + root.domeRadius
            y: root.dockHeight - root.domeRadius
            width: Math.max(0, root.domeWidth - root.domeRadius * 2)
            height: root.domeRadius
            intersection: Intersection.Combine
        }
        // Franja de chips: justo encima de los iconos, no en el borde superior.
        Region {
            x: 0
            y: root.iconY - root.chipBand
            width: root.surfaceWidth
            height: root.chipBand
            intersection: Intersection.Combine
        }
        // Banda de iconos proyectados: siempre activa, nunca dentro de la
        // pantalla del deck.
        Region {
            x: 0
            y: root.iconY
            width: root.surfaceWidth
            height: root.iconBand
            intersection: Intersection.Combine
        }
    }

    Behavior on sideMargin {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on dockHeight {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    function resolveIcon(cls) {
        return DockActions.iconForClass(cls)
    }

    function resolveName(cls) {
        const entry = DesktopEntries.heuristicLookup(cls)
        if (entry && entry.name) return entry.name
        return String(cls).replace(/^com\./, "").replace(/\.(exe|desktop)$/i, "")
    }

    function wsKey(ws) {
        if (!ws) return ""
        return String(ws.id !== undefined && ws.id !== null ? ws.id : ws.name)
    }

    function windowWorkspaceKey(w) {
        if (!w) return ""
        if (w.workspace) return root.wsKey(w.workspace)
        const raw = w.lastIpcObject ? w.lastIpcObject : {}
        return raw.workspace ? root.wsKey(raw.workspace) : ""
    }

    function noteHomeWs(w, ws) {
        const key = DockActions.keyOf(w)
        if (!key || !ws) return
        const m = {}
        for (var k in root.homeWsByAddress) m[k] = root.homeWsByAddress[k]
        m[key] = String(ws)
        root.homeWsByAddress = m
    }

    // "En pantalla" = presente y no minimizada en el workspace dado. Si no
    // hay workspace de referencia, vale cualquier ventana no minimizada.
    function visibleInWorkspace(w, ws) {
        if (!w || DockActions.isMinimized(w)) return false
        return !ws || root.windowWorkspaceKey(w) === ws
    }

    function minimizedInWorkspace(app, ws) {
        if (!app) return []
        return app.windows.filter(function(w) {
            if (!DockActions.isMinimized(w)) return false
            if (!ws) return true
            const home = root.homeWsByAddress[DockActions.keyOf(w)]
            // homeWsByAddress vive solo en memoria: al recargar Quickshell se
            // pierde y la ventana quedaba atrapada en special:minimized (el
            // icono del dock no hacia nada). Si no hay registro, restaurar en
            // el workspace actual; con registro se mantiene el filtro original.
            return home === undefined || home === ws
        })
    }

    function rememberWindow(cls, w) {
        if (!w || !cls) return
        const m = {}
        for (var k in root.lastFocusedByClass) m[k] = root.lastFocusedByClass[k]
        m[cls] = { address: DockActions.keyOf(w), ts: Date.now() }
        root.lastFocusedByClass = m
    }

    function rememberFocus() {
        const active = Hyprland.activeToplevel
        if (!active) return
        const raw = active.lastIpcObject ? active.lastIpcObject : {}
        const cls = raw.initialClass || raw.class || ""
        if (!cls) return
        const m = {}
        for (var k in root.lastFocusedByClass) m[k] = root.lastFocusedByClass[k]
        m[cls] = { address: DockActions.keyOf(active), ts: Date.now() }
        root.lastFocusedByClass = m
    }

    // lastIpcObject de las ventanas abiertas despues de arrancar Quickshell
    // viene incompleto hasta que se pide un refresh completo. Solo hace falta
    // al abrir/cerrar ventanas o cambiar de workspace, no en cada foco/movimiento.
    function refreshAndRebuild() {
        Hyprland.refreshToplevels()
        root.rebuild()
    }

    function rebuild() {
        const src = (Hyprland.toplevels && Hyprland.toplevels.values)
            ? Hyprland.toplevels.values : []
        const activeKey = DockActions.keyOf(Hyprland.activeToplevel)
        const groups = {}
        const order = []

        for (var i = 0; i < src.length; i++) {
            const t = src[i]
            const raw = t && t.lastIpcObject ? t.lastIpcObject : {}
            if (raw.mapped === false) continue

            const cls = raw.initialClass || raw.class || ""
            if (!cls) continue
            // La ventana flotante del switcher es parte de Quickshell, no una app.
            if (cls === "org.quickshell") continue

            let g = groups[cls]
            if (!g) {
                g = {
                    cls: cls,
                    icon: root.resolveIcon(cls),
                    name: root.resolveName(cls),
                    windows: [],
                    focused: false,
                    allMinimized: true,
                    lastAddress: "",
                    lastWindow: null
                }
                groups[cls] = g
                order.push(cls)
            }

            g.windows.push(t)
            if (!DockActions.isMinimized(t)) {
                g.allMinimized = false
                root.noteHomeWs(t, root.windowWorkspaceKey(t))
            }

            const key = DockActions.keyOf(t)
            if ((key && key === activeKey) || t.activated) {
                g.focused = true
                g.lastAddress = key
                g.lastWindow = t
            }
        }

        // stableId es un contador monotónico de Hyprland asignado al crear
        // cada ventana. Ordena por apertura; al cerrarse una, las demas se
        // renumera solas porque el Repeater usa index + 1 sobre esta lista.
        for (var s = 0; s < order.length; s++) {
            groups[order[s]].windows.sort(function(a, b) {
                const ra = a && a.lastIpcObject ? a.lastIpcObject : {}
                const rb = b && b.lastIpcObject ? b.lastIpcObject : {}
                return parseInt(String(ra.stableId || "0"), 16)
                    - parseInt(String(rb.stableId || "0"), 16)
            })
        }

        // Si la app no tiene ventana enfocada, usar la ultima recordada.
        for (var j = 0; j < order.length; j++) {
            const group = groups[order[j]]
            if (!group.lastAddress && root.lastFocusedByClass[group.cls]) {
                const mem = root.lastFocusedByClass[group.cls]
                group.lastAddress = mem.address
                for (var k = 0; k < group.windows.length; k++) {
                    if (DockActions.keyOf(group.windows[k]) === mem.address) {
                        group.lastWindow = group.windows[k]
                        break
                    }
                }
            }
            if (!group.lastWindow) group.lastWindow = group.windows[0]
        }

        root.apps = order.map(function(c) { return groups[c] })
    }

    function activate(app) {
        if (!app || !app.windows.length) return

        const currentWs = root.wsKey(Hyprland.focusedWorkspace)
        const visible = app.windows.filter(function(w) {
            return root.visibleInWorkspace(w, currentWs)
        })

        if (visible.length > 0) {
            // Minimizar por ESTADO, no por foco: cualquier ventana de la app
            // que este en pantalla en este workspace se minimiza, hace falta
            // haberla enfocado antes ni pasar el mouse por encima.
            for (var j = 0; j < visible.length; j++) {
                root.noteHomeWs(visible[j], currentWs)
                DockActions.minimize(visible[j])
            }
        } else {
            // No queda nada visible: volver al frente solo lo que se minimizo
            // desde este workspace. Se recuerda la ultima para dejarla enfocada.
            const targets = root.minimizedInWorkspace(app, currentWs)
            for (var k = 0; k < targets.length; k++) {
                DockActions.restore(targets[k], root.cursorX, root.cursorY)
                root.noteHomeWs(targets[k], currentWs)
            }
            if (targets.length)
                root.rememberWindow(app.cls, targets[targets.length - 1])
        }

        // El overlay se cierra con la misma animacion del burst, sin cortes.
        root.beginHide()
        root.rebuild()
    }

    // --- Overlay: chips por ventana -----------------------------------------

    function showHover(index) {
        root.cursorSawOutside = false
        root.cancelHideHover()
        const changed = root.hoveredIndex !== index
        root.hovering = true
        root.hoveredIndex = index
        if (changed) {
            // Reinicia el burst, tambien al pasar de una app a otra.
            root.spread = 0
            root.restartSpread(1)
            if (root.hoveredWindowCount > 1) chipRippleAnim.restart()
        } else if (root.spread < 0.99) {
            root.animateSpread(1)
        }
    }

    // Cualquier entrada (icono, chip o zona del dock) cancela el cierre.
    // Ademas revierte un cierre que ya hubiera empezado: antes solo se paraba
    // el timer y la animacion de cierre seguia, causando el parpadeo.
    function cancelHideHover() {
        hideTimer.stop()
        if (root.hovering && root.spread < 0.99)
            root.animateSpread(1)
    }

    function scheduleHideHover() {
        if (!hideTimer.running) hideTimer.restart()
    }

    function beginHide() {
        // No cerrar hasta que el cursor haya sido visto fuera por Hyprland:
        // un onExited falso justo al abrir no debe mover los chips.
        if (!root.cursorSawOutside || root.cursorInsideDock) return
        if (root.hovering) root.animateSpread(0)
    }

    // Click en un chip: actua sobre esa ventana, no sobre toda la app.
    function activateWindow(w) {
        if (!w) return
        const currentWs = root.wsKey(Hyprland.focusedWorkspace)
        const raw = w.lastIpcObject ? w.lastIpcObject : {}
        const cls = raw.initialClass || raw.class
            || (root.hoveredApp ? root.hoveredApp.cls : "")

        if (root.visibleInWorkspace(w, currentWs)) {
            // Visible en este workspace -> minimizar, aunque no tenga el foco.
            root.noteHomeWs(w, currentWs)
            DockActions.minimize(w)
        } else {
            // Minimizada (o en otro workspace) -> restaurar en el activo.
            DockActions.restore(w, root.cursorX, root.cursorY)
            root.noteHomeWs(w, currentWs)
        }
        root.rememberWindow(cls, w)

        // No cerramos el overlay: mientras el puntero siga sobre el dock los
        // chips quedan disponibles para clickear varios en secuencia.
        root.rebuild()
    }

    // Gracia para ir del icono a los chips o de un chip a otro. Cualquier
    // entrada la cancela; solo cierra si no llegó ninguna entrada en 500 ms.
    Timer {
        id: hideTimer
        interval: 500
        onTriggered: root.beginHide()
    }

    NumberAnimation {
        id: spreadAnim
        target: root
        property: "spread"
        duration: 320
        easing.type: Easing.OutBack
    }

    // Si ya vamos hacia el mismo objetivo, no reinicia: asi el watchdog puede
    // confirmar "sigo adentro" cada tick sin cortar la animacion a medias.
    function animateSpread(to) {
        if (root.spreadTarget === to && spreadAnim.running) return
        root.spreadTarget = to
        spreadAnim.to = to
        spreadAnim.restart()
    }

    // Fuerza un burst nuevo desde cero (cambio de app).
    function restartSpread(to) {
        spreadAnim.stop()
        root.spreadTarget = -1
        root.animateSpread(to)
    }

    Connections {
        target: spreadAnim
        function onFinished() {
            if (root.spread < 0.001) {
                root.hovering = false
                root.hoveredIndex = -1
            }
        }
    }

    // Ripple del centro del dock, calcado del hub superior.
    ParallelAnimation {
        id: chipRippleAnim
        NumberAnimation {
            target: chipRipple
            property: "scale"
            from: 0.6
            to: 1.9
            duration: 480
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: chipRipple
            property: "opacity"
            from: 0.65
            to: 0
            duration: 480
            easing.type: Easing.OutCubic
        }
    }

    Component.onCompleted: {
        rememberFocus()
        refreshAndRebuild()
        root.publishLayout()
    }

    // Zona del dock debajo de iconos y chips: cancela el cierre cuando el mouse
    // esta en los huecos. No consume clics y su onExited NO cierra nada (era la
    // causa del parpadeo: eventos falsos al recrearse los delegates).
    MouseArea {
        id: presenceArea
        x: root.windowOffsetX
        y: 0
        width: root.windowWidth
        height: root.dockHeight
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onEntered: root.cancelHideHover()
    }

    // Posicion real del cursor segun Hyprland. Fuente de verdad para no cerrar
    // los chips mientras el mouse esta quieto sobre el icono o yendo a un chip.
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m) return
                root.cursorX = parseInt(m[1], 10)
                root.cursorY = parseInt(m[2], 10)
                if (root.cursorInsideDock) {
                    root.cursorLastInside = true
                    root.cancelHideHover()
                } else if (root.cursorLastInside) {
                    // Solo el PRIMER cambio a "fuera" habilita el cierre. Las
                    // lecturas viejas que siguen llegando se ignoran.
                    root.cursorLastInside = false
                    if (root.hovering) {
                        root.cursorSawOutside = true
                        root.scheduleHideHover()
                    }
                }
            }
        }
    }

    Timer {
        interval: 400
        repeat: true
        running: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            root.rememberFocus()
            root.rebuild()
        }
        function onRawEvent(event) {
            switch (event.name) {
                case "window":
                case "workspace":
                    root.refreshAndRebuild()
                    break
                case "movewindow":
                case "focusedmon":
                    root.rebuild()
                    break
            }
        }
    }

    // Red de seguridad por si algun evento IPC se pierde.
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refreshAndRebuild()
    }

    // Marco blanco frio de panel de nave: solo 6 px mas grande que el domo
    // y centrado en el. Crece junto con la pantalla cuando se abren apps.
    // Es decorativo: no tiene MouseArea y la mask sigue recortando solo la
    // capsula y la franja de chips.
    // Resplandor rojo pulsante detras del marco del deck. Solo en estado
    // critico; no altera la mascara ni la geometria del dock.
    Canvas {
        id: halo
        anchors.fill: parent
        z: -1
        opacity: CriticalState.level * (CriticalState.pulse ? 1 : 0.4)

        onPaint: {
            const ctx = getContext("2d")
            const cx = width / 2
            const cy = height - root.domeRadius / 2
            const c = CriticalState.alertColor
            ctx.clearRect(0, 0, width, height)
            const g = ctx.createRadialGradient(cx, cy, 8, cx, cy, 120)
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.32))
            g.addColorStop(0.6, Qt.rgba(c.r, c.g, c.b, 0.10))
            g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
            ctx.fillStyle = g
            ctx.fillRect(0, 0, width, height)
        }
        Component.onCompleted: requestPaint()
    }

    Canvas {
        id: chassis
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: root.surfaceWidth
        height: root.domeRadius + root.bezelMargin
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        // El ancho del Canvas ya no sigue al domeWidth (ahora es fijo para
        // contener el riel), asi que hay que pedir el repintado cuando el
        // marco se mueve o cambia de tamano al entrar/salir apps.
        Connections {
            target: root
            function onDomeWidthChanged() { chassis.requestPaint() }
            function onDomeOffsetChanged() { chassis.requestPaint() }
            function onFrameXChanged() { chassis.requestPaint() }
        }

        Connections {
            target: CriticalState
            function onLevelChanged() { chassis.requestPaint() }
            function onPulseChanged() { chassis.requestPaint() }
            function onLedStepChanged() { chassis.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = root.surfaceWidth
            const h = height
            const fw = root.domeWidth + root.bezelMargin * 2
            const fx = root.frameX
            const railH = 7
            const railY = h - railH
            const rout = root.domeRadius + root.bezelMargin
            const body = Theme.bezelBody
            const edge = Theme.bezelEdge
            const hi = Theme.bezelHighlight
            const gasket = Theme.bezelGasket
            const shCol = Theme.bezelShadow
            const rgba = function(col, alpha) {
                return Qt.rgba(col.r, col.g, col.b,
                    col.a * (alpha === undefined ? 1 : alpha))
            }
            // Mezcla cualquier color del panel con el color de la alerta segun
            // su nivel. Con level=0 devuelve el color original, sin cambios.
            const crit = function(col, alpha) {
                const t = CriticalState.level
                const alert = CriticalState.alertColor
                return Qt.rgba(
                    col.r + (alert.r - col.r) * t,
                    col.g + (alert.g - col.g) * t,
                    col.b + (alert.b - col.b) * t,
                    col.a * (alpha === undefined ? 1 : alpha))
            }
            ctx.clearRect(0, 0, w, h)

            // Marco: la capsula del domo expandida bezelMargin px. Mismos
            // centros de arco y radio domeRadius + margen, asi que el blanco
            // mide 6 px en todo el contorno y acompana la curva del visor.
            const framePath = function() {
                ctx.beginPath()
                ctx.moveTo(fx + rout, 0)
                ctx.lineTo(fx + fw - rout, 0)
                ctx.arc(fx + fw - rout, h, rout, -Math.PI / 2, 0)
                ctx.lineTo(fx, h)
                ctx.arc(fx + rout, h, rout, Math.PI, Math.PI * 1.5)
                ctx.closePath()
            }

            // Riel inferior: tramo plano en y=h, extremos con caida recta a
            // 45 grados hacia el borde y terminal redondeado de 2 px.
            const railPath = function() {
                const tipR = 2
                const drop = tipR + (railH - tipR * 2)
                ctx.beginPath()
                ctx.moveTo(tipR, h)
                ctx.lineTo(w - tipR, h)
                ctx.arc(w - tipR, h - tipR, tipR,
                    Math.PI / 2, -Math.PI / 2, true)
                ctx.lineTo(w - drop, railY)
                ctx.lineTo(drop, railY)
                ctx.lineTo(tipR, h - tipR * 2)
                ctx.arc(tipR, h - tipR, tipR,
                    -Math.PI / 2, Math.PI / 2, true)
                ctx.closePath()
            }

            // Bus luminoso sobre el riel: acero azul, canal oscuro, trazo
            // cian segmentado, modulos repetidos, chevrones al dock y bandas
            // de aviso ambar en los extremos. Todo recortado al riel.
            const railDetails = function() {
                ctx.save()
                railPath()
                ctx.clip()

                const steel = ctx.createLinearGradient(0, railY, 0, h)
                steel.addColorStop(0, rgba(Theme.panelSteelLo, 1))
                steel.addColorStop(0.55, rgba(Theme.bezelBody, 0.9))
                steel.addColorStop(1, rgba(Theme.panelSteelHi, 0.95))
                ctx.fillStyle = steel
                ctx.fillRect(0, railY, w, railH)

                ctx.fillStyle = rgba(Theme.panelSlot, 0.92)
                ctx.fillRect(0, railY + 2.5, w, 2)

                ctx.strokeStyle = crit(Theme.panelTrace, 0.95)
                ctx.lineWidth = 1
                for (let x = 6; x < w - 6; x += 18) {
                    ctx.beginPath()
                    ctx.moveTo(x, railY + 3.5)
                    ctx.lineTo(Math.min(x + 11, w - 6), railY + 3.5)
                    ctx.stroke()
                }

                ctx.strokeStyle = crit(Theme.panelTraceDim, 0.8)
                ctx.beginPath()
                ctx.moveTo(0, railY + 5)
                ctx.lineTo(w, railY + 5)
                ctx.stroke()

                for (let x = 24; x < w - 24; x += 40) {
                    ctx.strokeStyle = rgba(Theme.panelSteelHi, 0.9)
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(x, railY + 0.5)
                    ctx.lineTo(x, railY + 2)
                    ctx.stroke()
                    ctx.beginPath()
                    ctx.moveTo(x, railY + 5)
                    ctx.lineTo(x, h - 0.5)
                    ctx.stroke()
                    const idx = Math.floor(x / 40)
                    const lit = CriticalState.sunMode
                        ? (idx % 4 === CriticalState.ledStep)
                        : ((idx + CriticalState.ledStep) % 2 === 0)
                    const ledA = CriticalState.level > 0 ? (lit ? 1 : 0.2) : 0.95
                    ctx.fillStyle = (idx % 2 === 0)
                        ? crit(Theme.panelAmber, ledA)
                        : crit(Theme.panelTrace, ledA)
                    ctx.beginPath()
                    ctx.arc(x + 6, railY + 1.2, lit ? 1.3 : 0.9, 0, 2 * Math.PI)
                    ctx.fill()
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.95)
                    ctx.fillRect(x + 12, railY + 1, 5, 5)
                }

                const chevron = function(cx, dir) {
                    ctx.fillStyle = crit(Theme.panelTrace, 0.98)
                    ctx.beginPath()
                    ctx.moveTo(cx, railY + 3.5)
                    ctx.lineTo(cx - 5 * dir, railY + 0.5)
                    ctx.lineTo(cx - 5 * dir, h - 0.5)
                    ctx.closePath()
                    ctx.fill()
                }
                chevron(fx - 18, 1)
                chevron(fx + fw + 18, -1)

                const warnA = CriticalState.level > 0
                    ? (CriticalState.pulse ? 1 : 0.28) : 0.9
                for (let i = 0; i < 3; i++) {
                    const xl = 10 + i * 7
                    const xr = w - 15 - i * 7
                    ctx.fillStyle = crit(Theme.panelAmber, warnA)
                    ctx.fillRect(xl, railY, 3, railH)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.85)
                    ctx.fillRect(xl + 3, railY, 2, railH)
                    ctx.fillStyle = crit(Theme.panelAmber, warnA)
                    ctx.fillRect(xr, railY, 3, railH)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.85)
                    ctx.fillRect(xr + 3, railY, 2, railH)
                }
                ctx.restore()
            }

            // Filetes en los vertices invertidos donde el marco capsular se
            // une al riel. Arrancan sobre el borde REAL del marco (no en fx)
            // y se abren 48 px sobre la barra, sin dejar puntas sueltas.
            const gussetPath = function() {
                const r = 48
                const rise = 26
                const y0 = railY - rise
                const dx = rout - Math.sqrt(rout * rout
                    - (h - y0) * (h - y0))
                const xl = fx + dx
                const xr = fx + fw - dx
                ctx.beginPath()
                ctx.moveTo(xl, y0)
                ctx.quadraticCurveTo(xl, railY, fx - r, railY)
                ctx.lineTo(fx, railY)
                ctx.closePath()
                ctx.moveTo(xr, y0)
                ctx.quadraticCurveTo(xr, railY, fx + fw + r, railY)
                ctx.lineTo(fx + fw, railY)
                ctx.closePath()
            }

            // Panel del instrumento: bisel marcado, rejilla, LEDs de estado
            // multicolor, grabados y serial. Solo en el tramo plano.
            const panelDetails = function(cy, by, label) {
                const mid = fx + fw / 2
                const x0 = fx + rout + 4
                const x1 = fx + fw - rout - 4
                const span = x1 - x0
                const slots = Math.max(3, Math.min(7, Math.floor(span / 10)))
                const spacing = 8
                const start = mid - (slots - 1) * spacing / 2
                const colors = [Theme.hudGreen, Theme.hudGreen,
                    Theme.panelTrace, Theme.panelAmber, Theme.panelAlert]

                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.moveTo(x0, by)
                ctx.lineTo(x1, by)
                ctx.strokeStyle = rgba(Theme.bezelHighlight, 0.7)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(x0, by + 1)
                ctx.lineTo(x1, by + 1)
                ctx.strokeStyle = rgba(Theme.bezelShadow, 0.5)
                ctx.stroke()

                ctx.fillStyle = rgba(Theme.panelSlot, 0.95)
                const vents = [x0 + 1, x0 + 4, x1 - 6, x1 - 3]
                for (let i = 0; i < vents.length; i++) {
                    ctx.fillRect(vents[i], cy - 1.5, 2, 3)
                }

                for (let i = 0; i < slots; i++) {
                    const px = start + i * spacing
                    const col = colors[i % colors.length]
                    const lit = CriticalState.sunMode
                        ? (i % 4 === CriticalState.ledStep)
                        : ((i + CriticalState.ledStep) % 2 === 0)
                    const a = CriticalState.level > 0 ? (lit ? 1 : 0.18) : 0.95
                    ctx.beginPath()
                    ctx.arc(px, cy, 2.2, 0, 2 * Math.PI)
                    ctx.fillStyle = rgba(Theme.panelSlot, 0.9)
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(px, cy, lit ? 1.5 : 1.25, 0, 2 * Math.PI)
                    ctx.fillStyle = crit(col, a)
                    ctx.fill()
                    ctx.beginPath()
                    ctx.arc(px - 0.35, cy - 0.35, 0.4, 0, 2 * Math.PI)
                    ctx.fillStyle = rgba(Theme.bezelHighlight, 0.85)
                    ctx.fill()
                }

                ctx.strokeStyle = rgba(Theme.panelTraceDim, 0.65)
                ctx.lineWidth = 1
                for (let i = -1; i <= 1; i++) {
                    ctx.beginPath()
                    ctx.moveTo(mid + i * 3, cy - 2.5)
                    ctx.lineTo(mid + i * 3, cy - 1.5)
                    ctx.stroke()
                }

                if (label && span > 90) {
                    ctx.save()
                    ctx.font = "5px '" + Theme.fontHud + "'"
                    ctx.fillStyle = rgba(Theme.panelTraceDim, 0.85)
                    ctx.fillText(label, x1 - 2 - label.length * 3, cy + 1.6)
                    ctx.restore()
                }
            }

            // --- Masa unica: riel + marco, acero azul de panel de nave ---
            const wash = ctx.createLinearGradient(0, 0, 0, h)
            wash.addColorStop(0, Theme.panelSteelHi)
            wash.addColorStop(0.35, Theme.bezelBody)
            wash.addColorStop(0.8, Theme.panelSteelLo)
            wash.addColorStop(1, Qt.darker(Theme.panelSteelLo, 1.2))
            ctx.fillStyle = wash
            railPath()
            ctx.fill()
            railDetails()
            ctx.fillStyle = wash
            framePath()
            ctx.fill()
            gussetPath()
            ctx.fill()

            // Contorno unico: solo el riel. Se pinta POR DETRAS del relleno,
            // asi que sobrevive unicamente lo que queda fuera de la silueta
            // unida. Sin trazos de curvas: no quedan puntitas grises.
            ctx.save()
            ctx.globalCompositeOperation = "destination-over"
            ctx.lineWidth = 3
            ctx.strokeStyle = rgba(edge)
            railPath()
            ctx.stroke()
            ctx.restore()

            // Sin filete superior: el labio es acero macizo de 6 px, del
            // mismo grosor que el resto del marco.

            // Hueco: la pantalla empieza 6 px dentro del marco, que ahora
            // esta corrido frameX respecto del Canvas. Se recorta al marco
            // para que ningun pixel del visor asome por las esquinas.
            ctx.save()
            framePath()
            ctx.clip()
            const sx = fx + root.bezelMargin
            const sw = root.domeWidth
            const r = root.domeRadius
            const top = root.bezelMargin
            ctx.beginPath()
            ctx.moveTo(sx + r, top)
            ctx.lineTo(sx + sw - r, top)
            ctx.arc(sx + sw - r, top + r, r, -Math.PI / 2, 0)
            ctx.lineTo(sx, top + r)
            ctx.arc(sx + r, top + r, r, Math.PI, Math.PI * 1.5)
            ctx.closePath()
            ctx.lineWidth = 5
            ctx.strokeStyle = rgba(shCol)
            ctx.stroke()
            ctx.lineWidth = 2
            ctx.strokeStyle = rgba(gasket)
            ctx.stroke()
            ctx.restore()

            // Dos micro-tornillos con ranura en el tramo plano del labio.
            const screws = [fx + rout + 4, fx + fw - rout - 4]
            for (let i = 0; i < screws.length; i++) {
                const screwY = 4
                ctx.beginPath()
                ctx.arc(screws[i], screwY, 1.1, 0, 2 * Math.PI)
                ctx.fillStyle = rgba(edge)
                ctx.fill()
                ctx.beginPath()
                ctx.arc(screws[i] - 0.35, screwY - 0.35, 0.35, 0, 2 * Math.PI)
                ctx.fillStyle = rgba(hi, 0.6)
                ctx.fill()
                ctx.beginPath()
                ctx.moveTo(screws[i] - 0.7, screwY)
                ctx.lineTo(screws[i] + 0.7, screwY)
                ctx.lineWidth = 0.8
                ctx.strokeStyle = rgba(gasket, 0.6)
                ctx.stroke()
            }

            // Bisel, LEDs, grabados y serial sobre el labio superior.
            panelDetails(3, 1, "NAV-07")
        }
        Component.onCompleted: requestPaint()
    }

    // La pantalla del dock: la misma media capsula de siempre. El marco
    // blanco frio esta en el Canvas de atras.
    Canvas {
        id: dome
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: root.domeWidth
        height: root.domeRadius
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        function capsulePath(ctx, w, r, top) {
            ctx.beginPath()
            ctx.moveTo(r, top)
            ctx.lineTo(w - r, top)
            ctx.arc(w - r, height, r, -Math.PI / 2, 0)
            ctx.lineTo(0, height)
            ctx.arc(r, height, r, Math.PI, Math.PI * 1.5)
            ctx.closePath()
        }

        // Pantalla recedida: mismos centros de arco que el chasis, radio
        // menor y tope mas abajo. El borde inferior coincide con la pantalla.
        function screenPath(ctx, w, r, inset) {
            ctx.save()
            ctx.translate(inset, 0)
            capsulePath(ctx, w - inset * 2, r - inset, inset)
            ctx.restore()
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = width
            const r = root.domeRadius
            const rout = r + root.bezelMargin
            // El visor coincide con el rebaje del chasis: un solo trazo,
            // igual que en el reloj, sin la segunda capsula desplazada.
            const inset = 0
            const hi = Theme.bezelHighlight
            const bg = Theme.hudBackground
            ctx.clearRect(0, 0, w, height)

            // Recorte al marco: la misma capsula expandida del chasis, para
            // que el verdoso no asome por la curva del borde.
            const x0 = -root.bezelMargin
            const y0 = -root.bezelMargin
            const x1 = w + root.bezelMargin
            const y1 = height
            ctx.save()
            ctx.beginPath()
            ctx.moveTo(x0 + rout, y0)
            ctx.lineTo(x1 - rout, y0)
            ctx.arc(x1 - rout, y1, rout, -Math.PI / 2, 0)
            ctx.lineTo(x0, y1)
            ctx.arc(x0 + rout, y1, rout, Math.PI, Math.PI * 1.5)
            ctx.closePath()
            ctx.clip()

            // Pantalla hundida: la sombra del hueco la dibuja el chasis.
            screenPath(ctx, w, r, inset)
            ctx.fillStyle = Qt.rgba(bg.r, bg.g, bg.b, bg.a)
            ctx.fill()

            // Scanlines y brillo, recortados a la pantalla para no teñir la
            // carcasa blanca.
            ctx.save()
            screenPath(ctx, w, r, inset)
            ctx.clip()
            const sl = Theme.hudScanline
            ctx.strokeStyle = Qt.rgba(sl.r, sl.g, sl.b, sl.a)
            ctx.lineWidth = 1
            for (let y = inset + 3; y < height; y += 3) {
                ctx.beginPath()
                ctx.moveTo(0, y + 0.5)
                ctx.lineTo(w, y + 0.5)
                ctx.stroke()
            }
            const green = Theme.hudGreenDim
            const glow = ctx.createLinearGradient(0, height, 0, inset)
            glow.addColorStop(0, Qt.rgba(green.r, green.g, green.b, 0.12))
            glow.addColorStop(1, Qt.rgba(green.r, green.g, green.b, 0))
            ctx.fillStyle = glow
            ctx.fillRect(0, 0, w, height)
            ctx.restore()

            // Filete interior del visor: 1 px frio, como en el reloj.
            screenPath(ctx, w, r, inset)
            ctx.lineWidth = 1
            ctx.strokeStyle = Qt.rgba(hi.r, hi.g, hi.b, hi.a * 0.4)
            ctx.stroke()
            ctx.restore()
        }
        Component.onCompleted: requestPaint()
    }

    // Efectos sobre la pantalla del deck, recortados a la misma media capsula:
    // grietas en void, ondas de calor en sun. El Sol nunca rompe la pantalla.
    Canvas {
        id: screenFx
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: root.domeWidth
        height: root.domeRadius
        opacity: CriticalState.level

        Connections {
            target: CriticalState
            function onScanChanged() { screenFx.requestPaint() }
            function onLevelChanged() { screenFx.requestPaint() }
            function onModeChanged() { screenFx.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            const w = width
            const h = height
            const r = root.domeRadius
            const c = CriticalState.alertColor
            const bright = CriticalState.alertBright
            ctx.clearRect(0, 0, w, h)

            ctx.save()
            ctx.beginPath()
            ctx.moveTo(r, 0)
            ctx.lineTo(w - r, 0)
            ctx.arc(w - r, h, r, -Math.PI / 2, 0)
            ctx.lineTo(0, h)
            ctx.arc(r, h, r, Math.PI, Math.PI * 1.5)
            ctx.closePath()
            ctx.clip()

            const g = ctx.createRadialGradient(w / 2, 0, 1, w / 2, 0, 46)
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b,
                CriticalState.voidMode ? 0.55 : 0.35))
            g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
            ctx.fillStyle = g
            ctx.fillRect(0, 0, w, h)

            if (CriticalState.voidMode) {
                const crack = function(pts, lw, alpha) {
                    ctx.beginPath()
                    ctx.moveTo(pts[0][0], pts[0][1])
                    for (let i = 1; i < pts.length; i++)
                        ctx.lineTo(pts[i][0], pts[i][1])
                    ctx.lineWidth = lw
                    ctx.strokeStyle = Qt.rgba(bright.r, bright.g, bright.b,
                        (bright.a > 0 ? bright.a : 1) * alpha)
                    ctx.stroke()
                }

                crack([[48, 0], [44, 10], [50, 17], [42, 25], [46, 34], [40, 45]],
                    1.4, 0.95)
                crack([[44, 10], [33, 13], [28, 20], [20, 21]], 1, 0.8)
                crack([[50, 17], [62, 14], [68, 20], [78, 19]], 1, 0.8)
                crack([[42, 25], [35, 31], [27, 32]], 0.8, 0.65)
                crack([[46, 34], [54, 39], [58, 45]], 0.8, 0.65)
                crack([[28, 20], [24, 29], [17, 31]], 0.7, 0.6)
                crack([[68, 20], [73, 29], [82, 31]], 0.7, 0.6)
            } else {
                // Ondas de calor: lineas tenues que suben y se deforman.
                for (let k = 0; k < 4; k++) {
                    const baseY = h - 8 - k * 9
                        - ((CriticalState.scan * 9) % 9)
                    ctx.beginPath()
                    for (let x = 6; x <= w - 6; x += 4) {
                        const y = baseY + Math.sin(x / 11 + k * 1.2
                            + CriticalState.scan * 6.28) * 1.5
                        if (x === 6) ctx.moveTo(x, y)
                        else ctx.lineTo(x, y)
                    }
                    ctx.lineWidth = 1
                    ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.34 - k * 0.06)
                    ctx.stroke()
                }
                ctx.fillStyle = Qt.rgba(bright.r, bright.g, bright.b,
                    CriticalState.pulse ? 0.85 : 0.3)
                ctx.fillRect(w / 2 - 12, h - 3, 24, 2)
            }

            const sy = CriticalState.scan * h
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b,
                CriticalState.voidMode ? 0.5 : 0.3)
            ctx.fillRect(0, sy - 1, w, 2)
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.12)
            ctx.fillRect(0, sy - 5, w, 10)
            ctx.restore()
        }
        Component.onCompleted: requestPaint()
    }

    // Los chips nacen sobre el icono de la app apuntada, en la franja mas
    // alta, y se abren en cono. La proyestion sale del icono, no del domo.
    Item {
        id: overlay
        anchors.left: parent.left
        anchors.right: parent.right
        y: root.iconY - root.chipBand
        height: root.chipBand
        visible: root.overlayInputActive

        Rectangle {
            id: chipRipple
            x: root.hoveredIconX - 10
            y: root.chipBand - 10
            width: 20
            height: 20
            radius: 10
            color: "transparent"
            border.width: Theme.glassBorderWidth
            border.color: Theme.glassRipple
            opacity: 0
        }

        Repeater {
            model: root.hoveredWindowCount > 1 ? root.hoveredApp.windows : []

            delegate: WindowChip {
                required property int index
                required property var modelData

                app: root.hoveredApp
                window: modelData
                number: index + 1
                focused: !!(modelData.activated
                    || DockActions.keyOf(modelData)
                       === DockActions.keyOf(Hyprland.activeToplevel))
                minimized: DockActions.isMinimized(modelData)
                spread: root.spread
                stretch: root.chipStretch
                deckY: root.chipBand

                // Parten juntos sobre el icono y se alinean en abanico.
                x: root.hoveredIconX - root.chipSize / 2
                   + (index - (root.hoveredApp.windows.length - 1) / 2)
                     * (root.chipSize + root.chipSpacing) * root.spread
                y: 2 + (1 - root.spread) * 12
                opacity: Math.min(1, root.spreadT * 1.3)

                onClicked: root.activateWindow(modelData)
                onHoverChanged: function(active) {
                    if (active) root.cancelHideHover()
                    else root.scheduleHideHover()
                }
            }
        }
    }

    // Iconos de apps: banda sobre el riel, anclada al borde izquierdo del
    // visor y creciendo hacia la izquierda. Nunca entran en la pantalla del
    // deck ni se superponen a los SNI de la derecha.
    Row {
        x: root.appRowX
        y: root.iconRowY
        spacing: root.appSpacing

        Repeater {
            model: root.apps

            delegate: DockIcon {
                required property var modelData
                required property int index

                app: modelData
                cellSize: root.iconSize
                onClicked: root.activate(modelData)
                onHoverChanged: function(active) {
                    if (active) root.showHover(index)
                    else root.scheduleHideHover()
                }
            }
        }
    }

    // La media luna solo contiene los dos controles del deck.
    DockDeckButtons {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: root.domeWidth
        height: root.domeRadius
    }

}
