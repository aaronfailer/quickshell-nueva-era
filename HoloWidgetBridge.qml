pragma Singleton
import QtQuick

// Puente entre los cinco iconos del riel superior que abren un mini holograma y su
// mini holograma. Mantiene un solo panel abierto: el ultimo icono clickeado.
// iconX/iconY siguen siendo el botón; sourceX/sourceY son el foco que cuelga
// debajo y del que nace la proyección.
QtObject {
    id: root

    property string openId: ""
    property int iconX: 0
    property int iconY: 0
    property int sourceX: 0
    property int sourceY: 0
    property int openedAt: 0

    function toggle(id, x, y, sx, sy) {
        if (root.openId === id) {
            root.close()
            return
        }
        root.openId = id
        root.iconX = x
        root.iconY = y
        root.sourceX = sx !== undefined ? sx : x
        root.sourceY = sy !== undefined ? sy : y
        root.openedAt = Date.now()
    }

    function close() {
        root.openId = ""
    }
}
