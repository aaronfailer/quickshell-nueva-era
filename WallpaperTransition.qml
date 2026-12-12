import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

// Capa de transicion a pantalla completa. Congela un frame del wallpaper viejo,
// precarga el video nuevo en mpvpaper y despues "come" el frame con la onda
// (papel que se quema / haz de luz / singularidad). El video nuevo ya esta
// reproduciendose debajo, asi aparece de a poco detras del frente expandiendose
// en lugar de saltar de golpe. El shader corre a resolucion completa para que
// el frame saliente no pierda nitidez.
PanelWindow {
    id: root

    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080
    readonly property int fxW: 1920
    readonly property int fxH: 1080
    readonly property string script: Quickshell.shellPath("live-wallpaper.sh")

    property bool windowVisible: false
    property bool starting: false
    property int modeIndex: 2
    property string pendingId: "void"
    property string freezePath: ""
    property real progress: 0
    property real tick: 0
    property real originX: 960
    property real originY: Theme.topClockBottom

    function indexFor(mode) {
        if (mode === "burn") return 0
        if (mode === "eclipse") return 1
        return 2
    }

    function durationFor(mode) {
        if (mode === "burn") return 1100
        if (mode === "eclipse") return 1300
        return 1800
    }

    function beginAnimation() {
        if (!root.starting) return
        root.starting = false
        root.progress = 0
        root.tick = 0
        progressAnim.duration = root.durationFor(WallpaperBridge.mode)
        progressAnim.restart()
    }

    function finish() {
        if (!root.windowVisible) return
        root.windowVisible = false
        root.progress = 0
        WallpaperBridge.finish(root.pendingId)
    }

    anchors.left: true
    anchors.top: true
    margins.left: 0
    margins.top: 0
    implicitWidth: root.screenW
    implicitHeight: root.screenH

    visible: root.windowVisible
    color: "transparent"
    focusable: false
    aboveWindows: true
    exclusiveZone: -1

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-nueva-era-wallpaper-fx"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        x: 0
        y: 0
        width: root.screenW
        height: root.screenH
    }

    Connections {
        target: WallpaperBridge
        function onRequested(mode, id, ox, oy) {
            root.modeIndex = root.indexFor(mode)
            root.pendingId = id
            root.originX = ox
            root.originY = oy
            root.freezePath = "/tmp/opencode/nueva-era/frozen-"
                + Date.now() + ".png"
            root.starting = true
            root.windowVisible = false
            frozen.source = ""
            // Primero se captura el video viejo, antes de tocar mpvpaper.
            freezeProc.exec(["bash", root.script, "freeze", root.freezePath])
        }
    }

    // Frame limpio del video saliente.
    Image {
        id: frozen
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        cache: false
        smooth: true
    }

    ShaderEffectSource {
        id: frozenSource
        sourceItem: frozen
        textureSize: Qt.size(root.fxW, root.fxH)
        hideSource: true
        smooth: true
    }

    ShaderEffect {
        id: fx
        anchors.fill: parent
        blending: true

        property var source: frozenSource
        property real uProgress: root.progress
        property int uMode: root.modeIndex
        property vector2d uOrigin: Qt.vector2d(
            root.originX / root.screenW, root.originY / root.screenH)
        property vector2d uResolution: Qt.vector2d(root.fxW, root.fxH)
        property real uTime: root.tick

        // Todos los colores del efecto viven en Theme.qml.
        property color uWarm: Theme.fxBurn
        property color uChar: Theme.fxChar
        property color uCool: Theme.fxEclipse
        property color uFrost: Theme.fxFrost
        property color uVoid: Theme.fxVoid
        property color uRim: Theme.fxRim

        fragmentShader: "shaders/wallpaper.frag.qsb"
    }

    NumberAnimation {
        id: progressAnim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 1100
        easing.type: Easing.InOutQuad
        onFinished: root.finish()
    }

    Timer {
        interval: 100
        running: root.windowVisible
        repeat: true
        onTriggered: root.tick += 0.1
    }

    Process {
        id: freezeProc
        command: ["bash", root.script, "freeze", root.freezePath]
        onExited: function(exitCode, exitStatus) {
            frozen.source = exitCode === 0 ? "file://" + root.freezePath : ""
            // El frame viejo tapa la carga del video nuevo: sin parpadeo negro.
            root.windowVisible = true
            preloadProc.exec(["bash", root.script, "preload", root.pendingId])
        }
    }

    Process {
        id: preloadProc
        command: ["bash", root.script, "preload", root.pendingId]
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0) {
                // Sin IPC no hay preload: se cambia igual y se anima despues.
                switchProc.exec(["bash", root.script, "switch", root.pendingId])
                return
            }
            root.beginAnimation()
        }
    }

    Process {
        id: switchProc
        command: ["bash", root.script, "switch", root.pendingId]
        onExited: function(exitCode, exitStatus) { root.beginAnimation() }
    }
}
