pragma Singleton
import QtQuick
import Quickshell.Io

// Metricas del sistema para los medidores circulares.
// CPU y RAM se leen de /proc (sin procesos externos). GPU con nvidia-smi.
Item {
    id: root

    property real cpu: 0
    property real ram: 0
    property real gpu: 0
    property real vram: 0
    property string ramText: "-- / -- GB"
    property string gpuText: "-- / -- MB"
    property var prevCpu: null

    // El refresh general del panel holografico usa este punto de entrada.
    function refresh() {
        statFile.reload()
        memFile.reload()
        gpuProc.running = true
    }

    function readCpu(t) {
        const line = t.split("\n")[0].trim().split(/\s+/)
        if (line.length < 6) return
        const vals = []
        for (var i = 1; i < 9 && i < line.length; i++) vals.push(Number(line[i]))
        let total = 0
        for (var j = 0; j < vals.length; j++) total += vals[j]
        const idle = vals[3] + (vals.length > 4 ? vals[4] : 0)
        if (root.prevCpu) {
            const dt = total - root.prevCpu.total
            const di = idle - root.prevCpu.idle
            if (dt > 0) root.cpu = Math.max(0, Math.min(1, 1 - di / dt))
        }
        root.prevCpu = { total: total, idle: idle }
    }

    function readMem(t) {
        let total = 0, avail = 0
        const lines = t.split("\n")
        for (var i = 0; i < lines.length; i++) {
            if (lines[i].indexOf("MemTotal:") === 0) total = Number(lines[i].split(/\s+/)[1])
            if (lines[i].indexOf("MemAvailable:") === 0) avail = Number(lines[i].split(/\s+/)[1])
        }
        if (total > 0) {
            root.ram = Math.max(0, Math.min(1, 1 - avail / total))
            root.ramText = (total / 1048576).toFixed(1) + " / "
                + ((total - avail) / 1048576).toFixed(1) + " GB"
        }
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onTextChanged: root.readCpu(text())
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onTextChanged: root.readMem(text())
    }

    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total",
            "--format=csv,noheader,nounits"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const first = text.trim().split("\n")[0]
                const p = first.split(",").map(function(s) { return Number(s.trim()) })
                if (p.length >= 3 && !isNaN(p[0])) {
                    root.gpu = Math.max(0, Math.min(1, p[0] / 100))
                    root.vram = p[2] > 0 ? p[1] / p[2] : 0
                    root.gpuText = p[1] + " / " + p[2] + " MB"
                }
            }
        }
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}
