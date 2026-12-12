import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// Lista holografica de workspaces. Cada fila muestra el numero/nombre, las
// ventanas que contiene y una miniatura en vivo del escritorio. Las miniaturas
// las genera scripts/workspace-thumbs.sh con grim + hyprctl (Hyprland no tiene
// captura nativa por workspace). Al elegir una fila se cambia y se cierra; el
// boton + crea el siguiente workspace libre, lo enfoca y tambien cierra.
PanelWindow {
    id: root

    readonly property int listW: 560
    readonly property int listH: 320
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080
    readonly property color accent: Theme.widgetColor("workspace")
    readonly property int sourceX: WorkspaceBridge.sourceX
        || WorkspaceBridge.iconX
    readonly property int sourceY: WorkspaceBridge.sourceY
        || WorkspaceBridge.iconY
    readonly property int originX: Math.max(4, Math.min(
        root.screenW - root.listW - 4,
        Math.floor(root.sourceX - root.listW / 2)))
    readonly property int originY: Math.max(4, Math.min(
        root.screenH - root.listH - 4,
        Math.floor(root.sourceY + Theme.topWidgetPanelGap)))
    readonly property string thumbDir: "/tmp/opencode/nueva-era-ws-thumbs"

    property bool windowVisible: false
    property bool closing: false
    property bool captureHide: false
    property real reveal: 0
    property var workspaces: []
    property int refreshedAt: 0
    property int openedAt: 0

    function refresh() {
        if (!root.windowVisible) return
        root.captureHide = true
        if (!thumbsProc.running) {
            thumbsProc.exec(["bash", Quickshell.shellPath("scripts/workspace-thumbs.sh"),
                root.thumbDir])
        }
    }

    // Primer ID normal libre. La lista ya trae los workspaces del helper y el
    // activo se agrega por si el estado aun no se refresco.
    function nextWorkspaceId() {
        const used = ({ })
        for (var i = 0; i < root.workspaces.length; i++) {
            used[String(root.workspaces[i].id)] = true
        }
        const active = Hyprland.focusedWorkspace
        if (active) used[String(active.id)] = true
        let n = 1
        while (used[String(n)]) n++
        return n
    }

    // Enfocar un ID inexistente crea el workspace. No se mueve ninguna ventana
    // ni se cierra el anterior: solo cambia el foco, como al elegir una fila.
    function addWorkspace() {
        const id = root.nextWorkspaceId()
        Hyprland.dispatch('hl.dsp.focus({ workspace = "' + id + '" })')
        WorkspaceBridge.close()
    }

    function show() {
        root.closing = false
        root.windowVisible = true
        root.openedAt = Date.now()
        root.refreshedAt = root.openedAt
        root.reveal = 0
        Qt.callLater(function() { root.reveal = 1 })
        focusTimer.restart()
        root.refresh()
    }

    function close() {
        if (!root.windowVisible || root.closing) return
        root.closing = true
        root.reveal = 0
        closeTimer.restart()
    }

    anchors.left: true
    anchors.top: true
    margins.left: root.originX
    margins.top: root.originY
    implicitWidth: root.listW
    implicitHeight: root.listH

    visible: root.windowVisible && !root.captureHide
    color: "transparent"
    focusable: true
    aboveWindows: false
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-workspaces"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    mask: Region {
        x: 0
        y: 0
        width: root.listW
        height: root.listH
    }

    Connections {
        target: WorkspaceBridge
        function onOpenChanged() {
            if (WorkspaceBridge.open) root.show()
            else root.close()
        }
    }

    Timer {
        id: closeTimer
        interval: 320
        onTriggered: {
            root.windowVisible = false
            root.closing = false
            root.captureHide = false
        }
    }

    Timer {
        id: focusTimer
        interval: 100
        onTriggered: keySurface.forceActiveFocus()
    }

    Item {
        id: keySurface
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: WorkspaceBridge.close()
    }

    Process {
        id: thumbsProc
        command: ["bash", Quickshell.shellPath("scripts/workspace-thumbs.sh"),
            root.thumbDir]
        onExited: {
            root.captureHide = false
            root.refreshedAt = Date.now()
            stateFile.reload()
        }
    }

    Timer {
        interval: 7000
        running: root.windowVisible
        repeat: true
        onTriggered: root.refresh()
    }

    FileView {
        id: stateFile
        path: root.thumbDir + "/state.json"
        onTextChanged: {
            try {
                const parsed = JSON.parse(text())
                root.workspaces = parsed.workspaces || []
            } catch (e) {
                root.workspaces = []
            }
        }
    }

    Component.onCompleted: stateFile.reload()

    // Cierre por clic fuera. Se suspende mientras se capturan miniaturas: la
    // lista se oculta unos instantes y el cursor podria quedar "afuera".
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m || !root.windowVisible || root.captureHide) return
                if (Date.now() - root.refreshedAt < 600) return
                const x = parseInt(m[1], 10)
                const y = parseInt(m[2], 10)
                const inside = x >= root.originX
                    && x <= root.originX + root.listW
                    && y >= root.originY
                    && y <= root.originY + root.listH
                // El botón y su foco cuentan como "adentro": si no, el propio
                // clic inicial la cerraría al soltar.
                const insideButton = Math.abs(x - WorkspaceBridge.iconX) <= 24
                    && Math.abs(y - WorkspaceBridge.iconY) <= 24
                const insideFocus = Math.abs(x - root.sourceX) <= 18
                    && Math.abs(y - root.sourceY) <= 18
                if (!inside && !insideButton && !insideFocus)
                    WorkspaceBridge.close()
            }
        }
    }

    Timer {
        interval: 280
        running: root.windowVisible
        repeat: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    Item {
        id: frame
        anchors.fill: parent
        opacity: root.reveal
        // Cuelga del riel superior: arranca arriba y baja a su sitio.
        y: -(1 - root.reveal) * 18

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.widgetBackground(root.accent)
            border.width: 1
            border.color: Theme.withAlpha(root.accent, 0.34)
        }

        Canvas {
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = Theme.withAlpha(root.accent, 0.05)
                ctx.lineWidth = 1
                for (let y = 4; y < height; y += 4) {
                    ctx.beginPath()
                    ctx.moveTo(0, y + 0.5)
                    ctx.lineTo(width, y + 0.5)
                    ctx.stroke()
                }
            }
            Component.onCompleted: requestPaint()
        }

        Rectangle {
            id: header
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 34
            color: "transparent"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "WORKSPACES"
                font.family: Theme.fontHud
                font.pixelSize: 11
                color: root.accent
            }

            Text {
                id: closeBtn
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "×"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: closeMouse.containsMouse ? Theme.holoRed : root.accent
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WorkspaceBridge.close()
                }
            }

            Text {
                id: addBtn
                anchors.right: closeBtn.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "+"
                font.family: Theme.fontIcons
                font.pixelSize: 18
                color: addMouse.containsMouse
                    ? root.accent : Theme.withAlpha(root.accent, 0.55)
                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.addWorkspace()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.withAlpha(root.accent, 0.34)
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.topMargin: 6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            spacing: 4

            Repeater {
                model: root.workspaces

                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property bool current: Hyprland.focusedWorkspace
                        && String(Hyprland.focusedWorkspace.id)
                           === String(modelData.id)

                    width: parent.width - 16
                    x: 8
                    height: 62

                    Rectangle {
                        anchors.fill: parent
                        radius: 4
                        color: rowMouse.containsMouse || parent.current
                            ? Theme.widgetFillHover(root.accent)
                            : Theme.widgetFill(root.accent)
                        border.width: parent.current ? 2 : 1
                        border.color: parent.current
                            ? root.accent : Theme.withAlpha(root.accent, 0.34)
                    }

                    Image {
                        id: thumb
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 108
                        height: 56
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        cache: false
                        source: modelData.thumb
                            ? "file://" + root.thumbDir + "/" + modelData.thumb
                            : ""
                        visible: status === Image.Ready
                    }

                    MultiEffect {
                        source: thumb
                        anchors.fill: thumb
                        visible: thumb.status === Image.Ready
                        colorization: 0.8
                        colorizationColor: root.accent
                        brightness: 0.1
                        opacity: 0.7
                    }

                    Rectangle {
                        anchors.fill: thumb
                        visible: thumb.status === Image.Ready
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.withAlpha(root.accent, 0.34)
                    }

                    Text {
                        anchors.left: thumb.right
                        anchors.leftMargin: 10
                        anchors.top: parent.top
                        anchors.topMargin: 6
                        text: "WS " + modelData.name
                            + (parent.current ? "  · ACTIVO" : "")
                        font.family: Theme.fontHud
                        font.pixelSize: 11
                        color: root.accent
                    }

                    Text {
                        anchors.left: thumb.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.top: parent.top
                        anchors.topMargin: 24
                        text: {
                            const wins = modelData.windows || []
                            if (!wins.length) return "Sin ventanas"
                            return wins.map(function(w) { return w.title || w.class })
                                .slice(0, 3).join("  ·  ")
                        }
                        font.family: Theme.fontData
                        font.pixelSize: Theme.fontSize9
                        color: Theme.withAlpha(root.accent, 0.55)
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Hyprland.dispatch('hl.dsp.focus({ workspace = "'
                                + modelData.id + '" })')
                            WorkspaceBridge.close()
                        }
                    }
                }
            }
        }
    }
}
