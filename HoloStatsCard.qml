import QtQuick
import "."

// Telemetria del sistema: barras de CPU, RAM y GPU alimentadas por
// StatsService, mas el uso de VRAM como dato extra.
Item {
    id: root

    Column {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.topMargin: 6
        anchors.bottomMargin: 4
        spacing: 2

        Text {
            width: parent.width
            text: "◈ SISTEMA // TELEMETRIA"
            font.family: Theme.fontHud
            font.pixelSize: 8
            font.bold: true
            color: Theme.holoGreen
        }

        HoloBar {
            width: parent.width
            height: 26
            label: "CPU"
            value: StatsService.cpu
            detail: "nucleos"
        }

        HoloBar {
            width: parent.width
            height: 26
            label: "RAM"
            value: StatsService.ram
            detail: StatsService.ramText
            barColor: Theme.holoCyan
        }

        HoloBar {
            width: parent.width
            height: 26
            label: "GPU"
            value: StatsService.gpu
            detail: StatsService.gpuText
            barColor: Theme.holoAmber
        }

        Text {
            width: parent.width
            text: "VRAM " + Math.round(StatsService.vram * 100) + "%"
                  + "   " + StatsService.gpuText
            font.family: Theme.fontHud
            font.pixelSize: 8
            elide: Text.ElideRight
            color: Theme.holoDim
        }
    }
}
