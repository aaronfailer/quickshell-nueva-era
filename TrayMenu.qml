import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

// Menu contextual de la bandeja, estilo Windows pero con la paleta del theme:
// rectangulo de puntas redondeadas con las opciones apiladas, una debajo de la
// otra. Combina entradas reales DBusMenu con acciones genericas.
PanelWindow {
    id: root

    property var entry: null
    property bool opened: false
    property int anchorX: 0
    property int anchorY: 0
    // La bandeja vive sobre el dock: el menu se abre hacia arriba del icono.
    property bool openAbove: false
    // Rect del icono que abrio el menu: mientras el cursor siga ahi, el menu
    // no se cierra por el chequeo de clic fuera.
    property int ownerX: -1
    property int ownerY: -1
    property int ownerW: 0
    property int ownerH: 0
    property int expandedIndex: -1
    property real openedAt: 0

    readonly property int menuWidth: 240
    readonly property int rowHeight: 30
    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080

    readonly property var generic: {
        const e = root.entry
        if (!e) return []
        const rows = [{ id: "show", label: "Mostrar", danger: false }]
        if (e.windows && e.windows.length) {
            rows.push({ id: "hide", label: "Ocultar", danger: false })
            rows.push({ id: "close", label: "Cerrar", danger: true })
        }
        return rows
    }

    QsMenuOpener {
        id: appMenu
        menu: (root.entry && root.entry.kind === "sni" && root.entry.item)
            ? root.entry.item.menu : null
    }

    QsMenuOpener {
        id: subMenu
        menu: (root.expandedIndex >= 0
            && root.expandedIndex < (appMenu.children.values || []).length)
            ? appMenu.children.values[root.expandedIndex] : null
    }

    function buildRows() {
        const rows = []
        const appVals = appMenu.children.values || []
        for (var i = 0; i < appVals.length; i++) {
            const e = appVals[i]
            if (e.isSeparator) {
                rows.push({ sep: true, label: "", enabled: true,
                    hasChildren: false, danger: false })
                continue
            }
            rows.push({
                sep: false,
                label: String(e.text || ""),
                enabled: e.enabled !== false,
                hasChildren: !!e.hasChildren,
                expanded: root.expandedIndex === i,
                appIndex: i,
                target: e,
                generic: "",
                danger: false
            })
            if (root.expandedIndex === i) {
                const children = subMenu.children.values || []
                for (var j = 0; j < children.length; j++) {
                    const c = children[j]
                    if (c.isSeparator) rows.push({ sep: true, label: "",
                        enabled: true, hasChildren: false, danger: false })
                    else rows.push({
                        sep: false,
                        label: String(c.text || ""),
                        enabled: c.enabled !== false,
                        hasChildren: false,
                        expanded: false,
                        appIndex: -1,
                        target: c,
                        generic: "",
                        danger: false
                    })
                }
            }
        }
        if (appVals.length && root.generic.length) rows.push({ sep: true })
        for (var k = 0; k < root.generic.length; k++) {
            const g = root.generic[k]
            rows.push({
                sep: false,
                label: g.label,
                enabled: true,
                hasChildren: false,
                expanded: false,
                appIndex: -1,
                target: null,
                generic: g.id,
                danger: g.danger
            })
        }
        return rows
    }

    property var rows: root.buildRows()

    function rowsHeight() {
        let h = 16
        for (var i = 0; i < root.rows.length; i++) {
            h += root.rows[i].sep ? 11 : root.rowHeight
        }
        return h
    }

    readonly property int menuX: Math.max(4, Math.min(
        root.anchorX - root.menuWidth / 2, root.screenW - root.menuWidth - 4))
    readonly property int menuY: root.openAbove
        ? Math.max(4, Math.min(
            root.anchorY - root.implicitHeight - 10,
            root.screenH - root.implicitHeight - 4))
        : Math.max(4, Math.min(
            root.anchorY, root.screenH - root.implicitHeight - 4))

    anchors.left: true
    anchors.top: true
    margins.left: root.menuX
    margins.top: root.menuY
    implicitWidth: root.menuWidth
    implicitHeight: root.rowsHeight()

    visible: root.opened
    color: "transparent"
    focusable: true
    aboveWindows: true
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-tray-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function close() {
        root.opened = false
        root.expandedIndex = -1
        root.entry = null
    }

    function runGeneric(id) {
        const e = root.entry
        if (!e) return
        if (id === "show") {
            if (e.kind === "sni" && e.item) e.item.activate()
            if (e.windows && e.windows.length) {
                for (var i = 0; i < e.windows.length; i++) {
                    DockActions.restore(e.windows[i])
                }
                Qt.callLater(function() { Hyprland.refreshToplevels() })
            }
        } else if (id === "hide") {
            if (e.windows && e.windows.length) {
                for (var j = 0; j < e.windows.length; j++) {
                    DockActions.minimize(e.windows[j])
                }
            }
        } else if (id === "close") {
            if (e.windows && e.windows.length) {
                for (var k = 0; k < e.windows.length; k++) {
                    Hyprland.dispatch('hl.dsp.window.close({ window = "'
                        + DockActions.dispatchAddress(e.windows[k]) + '" })')
                }
                Qt.callLater(function() { Hyprland.refreshToplevels() })
            }
        }
    }

    function pick(row) {
        if (!row || row.sep || !row.enabled) return
        if (row.generic !== "") {
            root.runGeneric(row.generic)
            root.close()
            return
        }
        if (!row.target) return
        if (row.hasChildren) {
            root.expandedIndex = (root.expandedIndex === row.appIndex)
                ? -1 : row.appIndex
            return
        }
        row.target.triggered()
        root.close()
    }

    onOpenedChanged: {
        if (root.opened) {
            root.openedAt = Date.now()
            menuSurface.forceActiveFocus()
        }
    }

    // PanelWindow no expone forceActiveFocus: el foco lo toma este Item interno.
    Item {
        id: menuSurface
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
    }

    // Cierre al clic fuera, con la posicion real del cursor (Hyprland). Hay una
    // gracia inicial porque el menu nace justo arriba del icono clickeado, y el
    // icono mismo cuenta como "adentro" para que no se cierre al soltar.
    Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const m = /(\d+)\s*,\s*(\d+)/.exec(text.trim())
                if (!m || !root.opened) return
                if (Date.now() - root.openedAt < 400) return
                const x = parseInt(m[1], 10)
                const y = parseInt(m[2], 10)
                const insideMenu = x >= root.menuX
                    && x <= root.menuX + root.menuWidth
                    && y >= root.menuY
                    && y <= root.menuY + root.implicitHeight
                const insideOwner = root.ownerW > 0
                    && x >= root.ownerX
                    && x <= root.ownerX + root.ownerW
                    && y >= root.ownerY
                    && y <= root.ownerY + root.ownerH
                if (!insideMenu && !insideOwner) root.close()
            }
        }
    }

    Timer {
        interval: 250
        running: root.opened
        repeat: true
        onTriggered: {
            if (!cursorProc.running) cursorProc.exec(["hyprctl", "cursorpos"])
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius10
        color: Theme.glassFill
        border.width: Theme.glassBorderWidth
        border.color: Theme.glassBorder
    }

    Column {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 0

        Repeater {
            model: root.rows

            delegate: Item {
                width: parent.width
                height: modelData.sep ? 11 : root.rowHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    radius: Theme.radius6
                    visible: !modelData.sep && rowArea.containsMouse
                    color: Theme.surfaceHover
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: root.rowHeight - 10
                    radius: 1.5
                    visible: !modelData.sep && rowArea.containsMouse
                    color: modelData.danger ? Theme.accentRedBright : Theme.accent
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    height: 1
                    visible: modelData.sep
                    color: Theme.glassInnerLine
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: parent.right
                    anchors.rightMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !modelData.sep
                    text: (modelData && modelData.label ? modelData.label : "")
                    font.family: Theme.fontData
                    font.pixelSize: Theme.fontSize11
                    elide: Text.ElideRight
                    color: !modelData.enabled ? Theme.textDisabled
                        : modelData.danger && rowArea.containsMouse
                            ? Theme.accentRedBright : Theme.textPrimary
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !modelData.sep && modelData.hasChildren
                    text: "▸"
                    font.family: Theme.fontIcons
                    font.pixelSize: Theme.fontSize11
                    color: Theme.accent
                }

                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(modelData)
                }
            }
        }
    }
}
