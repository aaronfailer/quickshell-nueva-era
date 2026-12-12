pragma Singleton
import QtQuick

// Puente entre el boton ⏻ del deck y su panel sobre la barra inferior.
QtObject {
    id: root

    property bool open: false
    property int iconX: 0
    property int iconY: 0
    property int openedAt: 0

    function toggle(x, y) {
        if (x !== undefined) {
            root.iconX = x
            root.iconY = y
            root.openedAt = Date.now()
        }
        root.open = !root.open
    }

    function show(x, y) {
        if (x !== undefined) {
            root.iconX = x
            root.iconY = y
            root.openedAt = Date.now()
        }
        root.open = true
    }

    function close() { root.open = false }
}
