pragma Singleton
import QtQuick
import Quickshell.Io

// Puente entre los tres cuerpos celestes y la capa de transicion. Guarda que
// wallpaper vivo esta corriendo (al arrancar siempre es el monochrome),
// evita clics duplicados mientras hay una transicion y publica el origen del
// efecto para que el shader sepa desde donde debe quemar/eclipsar/absorber.
QtObject {
    id: root

    property string currentId: "void"
    property bool busy: false
    property bool active: false
    property string mode: ""
    property string targetId: ""
    property real originX: 960
    property real originY: Theme.topClockBottom

    signal requested(string mode, string targetId, real ox, real oy)

    // El video sobrevive a una recarga de Quickshell: el manager no se reinicia
    // porque otro manager ya tiene el lock. Leemos el estado real al arrancar
    // para no creer que el monochrome esta activo cuando no lo esta.
    property var stateFile: FileView {
        path: "/tmp/opencode/nueva-era/current-video"
        onTextChanged: {
            const p = text().trim()
            if (p.indexOf("green-tree") >= 0) root.currentId = "sun"
            else if (p.indexOf("peaceful-meadow") >= 0) root.currentId = "moon"
            else root.currentId = "void"
        }
    }

    // El manager puede reescribir current-video justo despues de que arranque
    // Quickshell. Releer un poco mas tarde evita creer que el video anterior
    // sigue activo e ignorar un clic legitimo.
    property var initTimer: Timer {
        interval: 1200
        repeat: false
        onTriggered: root.stateFile.reload()
    }

    Component.onCompleted: root.initTimer.start()

    function configFor(id) {
        switch (id) {
            case "sun":  return { mode: "burn",        x: 90,   y: 90 }
            case "moon": return { mode: "eclipse",     x: 1830, y: 90 }
            default:     return { mode: "singularity", x: 960,
                y: Theme.topClockBottom }
        }
    }

    function request(id) {
        if (root.busy || root.currentId === id) return
        const cfg = root.configFor(id)
        root.busy = true
        root.active = true
        root.mode = cfg.mode
        root.targetId = id
        root.originX = cfg.x
        root.originY = cfg.y
        root.requested(cfg.mode, id, cfg.x, cfg.y)
    }

    function requestSun() { root.request("sun") }
    function requestMoon() { root.request("moon") }
    function requestVoid() { root.request("void") }

    // Lo llama la capa de transicion cuando el efecto termino y el video
    // nuevo ya esta corriendo en mpvpaper.
    function finish(id) {
        root.currentId = id
        root.busy = false
        root.active = false
    }
}
