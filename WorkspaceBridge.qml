pragma Singleton
import QtQuick

// Puente entre el botón del riel superior y la lista holográfica de workspaces.
// iconX/iconY siguen siendo el botón; sourceX/sourceY son el foco del que nace
// la proyección de la lista.
QtObject {
    id: root

    property bool open: false
    property int iconX: 0
    property int iconY: 0
    property int sourceX: 0
    property int sourceY: 0
    property int openedAt: 0

    function toggle(x, y, sx, sy) {
        if (x !== undefined) {
            root.iconX = x
            root.iconY = y
            root.sourceX = sx !== undefined ? sx : x
            root.sourceY = sy !== undefined ? sy : y
            root.openedAt = Date.now()
        }
        root.open = !root.open
    }

    function show(x, y, sx, sy) {
        if (x !== undefined) {
            root.iconX = x
            root.iconY = y
            root.sourceX = sx !== undefined ? sx : x
            root.sourceY = sy !== undefined ? sy : y
            root.openedAt = Date.now()
        }
        root.open = true
    }

    function close() { root.open = false }
}
