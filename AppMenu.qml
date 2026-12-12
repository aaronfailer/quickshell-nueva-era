import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

// Menu centrado con forma de agujero negro. Se abre con SUPER + SHIFT + M: el
// bind escribe un archivo y este FileView lo detecta. El horizonte crece desde
// un punto sin rebote y los iconos salen en espiral desde el centro, en orden
// alfabetico, sobre un disco de acrecion que gira.
PanelWindow {
    id: root
    readonly property int diameter: 420
    readonly property int visibleApps: 9
    property bool open: false
    property bool windowVisible: false
    property string query: ""
    property var results: []

    anchors.left: true
    anchors.right: true
    anchors.top: true
    anchors.bottom: true

    // La ventana ocupa toda la pantalla mientras el menu esta abierto: asi el
    // MouseArea de fondo captura los clics fuera del circulo y lo cierra. El
    // circulo de 420 px queda centrado en un Item interno (ver menuArea).
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080

    margins.left: 0
    margins.right: 0
    margins.top: 0
    margins.bottom: 0

    implicitWidth: root.screenW
    implicitHeight: root.screenH

    visible: root.windowVisible
    color: "transparent"
    focusable: true
    aboveWindows: true
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-appmenu"

    FileView {
        id: trigger
        path: "/tmp/opencode/nueva-era/menu.trigger"
        property bool initialized: false
        onTextChanged: {
            if (!trigger.initialized) {
                trigger.initialized = true
                return
            }
            if (trigger.text().trim() !== "") root.toggle()
        }
        Component.onCompleted: trigger.reload()
    }

    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: trigger.reload()
    }

    Timer {
        id: closeTimer
        interval: 720
        onTriggered: {
            root.windowVisible = false
            search.text = ""
        }
    }

    Timer {
        id: focusTimer
        interval: 80
        onTriggered: search.forceActiveFocus()
    }

    function toggle() {
        if (root.open) root.close()
        else root.show()
    }

    function show() {
        root.query = ""
        search.text = ""
        updateResults()
        root.windowVisible = true
        root.open = true
        focusTimer.restart()
    }

    function close() {
        root.open = false
        closeTimer.restart()
    }

    function updateResults() {
        const apps = (DesktopEntries.applications && DesktopEntries.applications.values)
            ? DesktopEntries.applications.values : []
        const q = root.query.toLowerCase().trim()
        const matches = []
        for (var i = 0; i < apps.length; i++) {
            const e = apps[i]
            if (!e || e.noDisplay) continue
            if (q) {
                const name = (e.name || "").toLowerCase()
                const keys = e.keywords ? e.keywords.join(" ").toLowerCase() : ""
                if (name.indexOf(q) === -1 && keys.indexOf(q) === -1) continue
            }
            matches.push(e)
        }
        matches.sort(function(a, b) {
            return String(a.name || "").localeCompare(String(b.name || ""))
        })
        root.results = matches.slice(0, root.visibleApps)
    }

    function launch(entry) {
        if (!entry) return
        if (typeof entry.execute === "function") entry.execute()
        else if (entry.command) Quickshell.execDetached(entry.command)
        root.close()
    }

    Component.onCompleted: updateResults()

    // El hub de la esquina superior derecha tambien abre/cierra este menu, sin
    // duplicar instancias ni tocar shell.qml. Publicamos el estado para que el
    // hub se expanda/retraiga incluso cuando se cierra con Escape o clic fuera.
    Connections {
        target: MenuBridge
        function onToggleRequested() { root.toggle() }
    }

    onOpenChanged: MenuBridge.menuOpen = root.open

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { root.updateResults() }
    }

    // Clic fuera del agujero negro cierra el menu (declarado primero = mas abajo).
    // Ahora la ventana es de pantalla completa, así que este MouseArea cubre
    // TODO lo que no sea el menu; los iconos y el buscador estan por encima.
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    // Geometria del menu: mantiene el area de 420 px centrada y las
    // coordenadas de los iconos (cx/cy = diameter/2) sin cambios.
    Item {
        id: menuArea
        anchors.centerIn: parent
        width: root.diameter
        height: root.diameter
    }

    // Agujero negro: reemplaza al viejo circulo de vidrio. Mantiene el area
    // de 396 px centrada, pero crece sin rebote y el disco de acrecion gira
    // mientras el menu esta abierto.
    BlackHole {
        anchors.centerIn: menuArea
        diameter: root.diameter - 24
        open: root.open
    }

    Item {
        id: ring
        anchors.fill: menuArea
        rotation: root.open ? 0 : -75
        Behavior on rotation {
            NumberAnimation { duration: 680; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: root.results

            delegate: MenuIcon {
                total: root.results.length
                shown: root.open
                cx: root.diameter / 2
                cy: root.diameter / 2
                onClicked: root.launch(app)
            }
        }
    }

    // Readout HUD sobre el horizonte: mismo tamano y posicion que el buscador
    // anterior, con prompt ">" y la fuente mono del HUD.
    Rectangle {
        anchors.horizontalCenter: menuArea.horizontalCenter
        anchors.verticalCenter: menuArea.verticalCenter
        width: 180
        height: 30
        radius: 15
        color: Theme.hudBackground
        border.width: Theme.glassHairlineWidth
        border.color: Theme.glassBorderSoft

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: ">"
            font.family: Theme.fontHud
            font.pixelSize: Theme.fontSize13
            font.bold: true
            color: Theme.hudGreen
        }

        Rectangle {
            anchors.left: parent.left
            anchors.leftMargin: 23
            anchors.top: parent.top
            anchors.topMargin: 6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            width: 1
            color: Theme.hudGreenDim
        }

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 29
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.fontHud
            font.pixelSize: Theme.fontSize13
            color: Theme.hudGreen
            selectByMouse: true
            onTextChanged: {
                root.query = text
                root.updateResults()
            }
            Keys.onEscapePressed: root.close()
        }
    }
}
