pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Reproductor activo: Spotify, Opera GX/Chromium o cualquier cliente MPRIS.
// Se prefiere el que esta reproduciendo; si ninguno lo esta, el primero.
Item {
    id: root

    property var player: null
    readonly property bool playing: !!(root.player && root.player.isPlaying)
    readonly property string title: root.player ? (root.player.trackTitle || "Sin titulo") : "Sin reproductor"
    readonly property string artist: root.player ? (root.player.trackArtist || "") : ""
    readonly property string artUrl: root.player ? (root.player.trackArtUrl || "") : ""
    readonly property string identity: root.player ? (root.player.identity || "") : ""

    // Los reproductores Chromium publican la portada como archivo temporal en
    // /tmp que puede caducar. Se copia a cache para que la Image pueda abrirla.
    property string coverUrl: ""
    property string lastArt: ""
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/nueva-era"

    function pick() {
        const list = (Mpris.players && Mpris.players.values) ? Mpris.players.values : []
        let chosen = null
        for (var i = 0; i < list.length; i++) {
            if (!list[i]) continue
            if (list[i].isPlaying) { chosen = list[i]; break }
            if (!chosen) chosen = list[i]
        }
        root.player = chosen
        root.maybeCacheArt()
    }

    function maybeCacheArt() {
        const u = root.artUrl
        if (u === root.lastArt) return
        root.lastArt = u
        if (u.indexOf("file://") === 0) {
            artProc.src = u.slice(7)
            artProc.running = true
            root.coverUrl = "file://" + root.cacheDir + "/cover"
        } else {
            root.coverUrl = u
        }
    }

    Process {
        id: artProc
        property string src: ""
        command: ["bash", "-c",
            "mkdir -p \"$1\" && rm -f \"$1/cover\" && cp \"$2\" \"$1/cover\" 2>/dev/null || true",
            "bash", root.cacheDir, artProc.src]
        stdout: StdioCollector {}
    }

    function toggle() { if (root.player) root.player.togglePlaying() }
    function next() { if (root.player) root.player.next() }
    function previous() { if (root.player) root.player.previous() }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.pick()
    }

    Component.onCompleted: root.pick()
}
