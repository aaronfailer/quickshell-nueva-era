import QtQuick
import "."

Item {
    id: root

    Row {
        anchors.centerIn: parent
        spacing: 2

        CircularGauge {
            value: StatsService.cpu
            barColor: Theme.accentRed
            caption: "CPU"
            detail: "procesador"
        }
        CircularGauge {
            value: StatsService.ram
            barColor: Theme.accentYellow
            caption: "RAM"
            detail: StatsService.ramText
        }
        CircularGauge {
            value: StatsService.gpu
            barColor: Theme.accentBlueBright
            caption: "GPU"
            detail: StatsService.gpuText
        }
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        text: "VRAM  " + Math.round(StatsService.vram * 100) + "%"
        font.family: Theme.fontData
        font.pixelSize: 8
        color: Theme.textDim
    }
}
