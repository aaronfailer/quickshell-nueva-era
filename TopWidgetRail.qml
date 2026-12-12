import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Seis botones macizos INCRUSTADOS en la banda metalica de la barra superior:
// tres a la izquierda del reloj y tres a la derecha. El tramo central queda
// libre para que el reloj siga recibiendo hover y clics. Los botones siguen
// siendo macizos, pero el haz ya no nace de ellos: sale del foco circular que
// cuelga apenas debajo de cada uno, fuera de la banda metálica.
PanelWindow {
    id: root

    readonly property int barWidth: Theme.topBarWidth
    readonly property int railHeight: Theme.topRailHeight
    readonly property int iconSize: Theme.topWidgetSize
    readonly property int spacing: Theme.topWidgetSpacing
    readonly property int groupW: root.iconSize * 3 + root.spacing * 2
    // El reloj mide 150 px y queda centrado. Los grupos se anclan a sus bordes
    // con 60 px de hueco para dejar lugar a los angulos de union del reloj.
    readonly property int clockWidth: Theme.topClockWidth
    readonly property int clockGap: Theme.topClockGap
    // Botones centrados en la banda metalica del riel de 40 px.
    readonly property int iconY: Math.floor(
        (root.railHeight - root.iconSize) / 2) + Theme.topWidgetDrop

    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int barLeft: Math.floor((root.screenW - root.barWidth) / 2)
    readonly property int centerX: root.barLeft + Math.floor(root.barWidth / 2)
    readonly property int streamX: root.centerX - Math.floor(root.clockWidth / 2)
        - root.clockGap - root.iconSize
    readonly property int keyboardX: root.centerX + Math.floor(root.clockWidth / 2)
        + root.clockGap
    readonly property int leftStart: root.streamX - (root.iconSize + root.spacing) * 2
    readonly property int rightStart: root.keyboardX
    readonly property int railW: root.barWidth

    function valueOf(v) { return typeof v === "function" ? v() : v }

    readonly property var entries: [
        {
            id: "bluetooth",
            glyph: function() {
                return HubWidgetState.hasBt
                    ? BluetoothUtil.iconFor(HubWidgetState.primary.icon)
                    : (HubWidgetState.hasVirtual ? "\uF11B" : "\uF294")
            },
            label: "BLUETOOTH",
            color: Theme.widgetColor("bluetooth")
        },
        {
            id: "volume",
            glyph: function() {
                return HubWidgetState.muted ? "󰝟"
                                             : (HubWidgetState.volume > 0.5 ? "󰕾" : "󰖀")
            },
            label: "VOLUMEN",
            color: Theme.widgetColor("volume")
        },
        {
            id: "stream",
            glyph: "󰄘",
            label: "STREAM",
            color: Theme.widgetColor("stream")
        },
        {
            id: "keyboard",
            glyph: "󰌌",
            label: "TECLADO",
            color: Theme.widgetColor("keyboard")
        },
        {
            id: "update",
            glyph: "󰓦",
            label: "ACTUALIZAR",
            color: Theme.widgetColor("update")
        },
        {
            id: "workspace",
            glyph: "▦",
            label: "WORKSPACES",
            color: Theme.widgetColor("workspace")
        }
    ]

    anchors.left: true
    anchors.top: true
    margins.left: root.barLeft
    margins.top: 0
    implicitWidth: root.railW
    implicitHeight: 118

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-nueva-era-top-widgets"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Solo los dos grupos de iconos toman input; el tramo del reloj queda
    // libre para que el holograma de HoloPanel siga recibiendo clics.
    mask: Region {
        Region {
            x: root.leftStart - root.barLeft
            y: root.iconY
            width: root.groupW
            height: root.iconSize
            intersection: Intersection.Combine
        }
        Region {
            x: root.rightStart - root.barLeft
            y: root.iconY
            width: root.groupW
            height: root.iconSize
            intersection: Intersection.Combine
        }
    }

    Repeater {
        model: root.entries

        delegate: Item {
            id: cell
            required property int index
            required property var modelData

            readonly property int globalX: root.barLeft + cell.x
                + root.iconSize / 2
            readonly property int globalY: root.iconY + root.iconSize / 2
            readonly property int focusY: root.iconY + root.iconSize
                + Theme.topWidgetFocusGap + Theme.topWidgetFocusSize / 2
            readonly property bool cellActive: modelData.id === "workspace"
                ? WorkspaceBridge.open
                : HoloWidgetBridge.openId === modelData.id

            x: (cell.index < 3 ? root.leftStart - root.barLeft
                               : root.rightStart - root.barLeft)
               + (cell.index % 3) * (root.iconSize + root.spacing)
            y: root.iconY
            width: root.iconSize
            height: root.iconSize

            PanelWidgetButton {
                anchors.fill: parent
                glyph: root.valueOf(modelData.glyph)
                label: modelData.label
                capColor: modelData.color
                active: cell.cellActive
                onClicked: {
                    if (modelData.id === "workspace") {
                        HoloWidgetBridge.close()
                        WorkspaceBridge.toggle(cell.globalX, cell.globalY,
                            cell.globalX, cell.focusY)
                    } else {
                        WorkspaceBridge.close()
                        HoloWidgetBridge.toggle(modelData.id,
                            cell.globalX, cell.globalY,
                            cell.globalX, cell.focusY)
                    }
                }
            }

            WidgetFocus {
                anchors.horizontalCenter: parent.horizontalCenter
                y: cell.y + cell.height + Theme.topWidgetFocusGap
                capColor: modelData.color
                active: cell.cellActive
            }
        }
    }
}
