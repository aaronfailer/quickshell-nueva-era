pragma Singleton
import QtQuick
import "."

// Estado de alerta de la interfaz, derivado del wallpaper activo:
//   void   -> critico rojo (grietas, singularidad)
//   sun    -> alerta termica ambar (sin grietas, ondas de calor)
//   normal -> apagado; el reloj y el dock conservan su verde original.
// Reloj, dock y deck leen estas senales para teñir rieles, prender LEDs y
// animar las pantallas. No define colores nuevos: todos vienen de Theme.qml.
Item {
    id: root

    // El singleton es un Item solo para poder alojar los Timer. No se agrega
    // a ninguna escena: no tiene width/height ni dibujo visible.

    readonly property string mode: WallpaperBridge.currentId === "void"
        ? "void"
        : (WallpaperBridge.currentId === "sun" ? "sun" : "normal")
    readonly property bool active: root.mode !== "normal"
    readonly property bool voidMode: root.mode === "void"
    readonly property bool sunMode: root.mode === "sun"

    // Paleta de la alerta: rojo para la singularidad, ambar para el calor.
    readonly property color alertColor: root.sunMode
        ? Theme.holoAmber : Theme.holoRed
    readonly property color alertBright: root.sunMode
        ? Theme.panelAmber : Theme.accentRedBright
    readonly property string label: root.sunMode
        ? "! TEMP HIGH" : "! SINGULARITY"

    // Jitter de textos y glifos: solo en el critico rojo. En el Sol la alerta
    // va quieta, en ambar, sin desplazamiento ni parpadeo.
    readonly property bool jitter: root.voidMode && root.glitch

    // 0 -> 1 con transicion suave al entrar/salir. Alimenta halo, etiqueta y
    // la mezcla de colores de los rieles. Las grietas solo existen en void.
    property real level: 0
    readonly property real crackLevel: root.voidMode ? root.level : 0

    // Parpadeo de LEDs y halo. Mas rapido en el Sol (urgencia termica).
    property bool pulse: false

    // Paso del barrido de LEDs: alterno en void, persecucion en sun.
    property int ledStep: 0

    // Salto irregular para digitos y glifos.
    property bool glitch: false
    property int ticks: 0

    // Barrido de la scanline, 0..1 en bucle de 1,8 s.
    property real scan: 0

    Behavior on level {
        NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
    }

    Timer {
        interval: root.sunMode ? 180 : 240
        running: root.active
        repeat: true
        onTriggered: {
            root.pulse = !root.pulse
            root.ledStep = (root.ledStep + 1) % 4
        }
    }

    Timer {
        interval: 110
        running: root.active
        repeat: true
        onTriggered: {
            root.ticks++
            root.glitch = (root.ticks % 7 === 0) || (root.ticks % 11 === 0)
        }
    }

    Timer {
        interval: 30
        running: root.active
        repeat: true
        onTriggered: root.scan = (root.scan + 1 / 60) % 1
    }

    function resetSignals() {
        root.pulse = false
        root.glitch = false
        root.scan = 0
        root.ledStep = 0
        root.ticks = 0
    }

    onModeChanged: {
        // Al cambiar de void a sun (o al reves) el nivel se mantiene para que
        // no haya parpadeo; solo se reinician los patrones de los LEDs.
        root.resetSignals()
    }

    onActiveChanged: {
        root.level = root.active ? 1 : 0
        if (!root.active) root.resetSignals()
    }

    Component.onCompleted: root.level = root.active ? 1 : 0
}
