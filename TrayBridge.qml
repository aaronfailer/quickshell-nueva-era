pragma Singleton
import QtQuick

// Puente de geometria entre AppDock y DockTray. AppDock publica la banda de
// iconos proyectados y el borde derecho real del visor; DockTray publica cuantos
// items SNI hay. La bandeja ya no se mide desde el extremo del riel: se ancla
// justo a la derecha del visor del dock.
QtObject {
    property bool chipsActive: false

    property int barLeft: 640
    property int barWidth: 640
    property int iconBandY: 1039
    property int iconSize: 26
    property int iconSpacing: 8
    property int sniCount: 0

    property int visorLeft: 912
    property int visorRight: 1008
    property int sniOriginX: 1020
}
