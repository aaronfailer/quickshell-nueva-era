pragma Singleton
import QtQuick

// Puente entre el hub de la esquina superior derecha y el menu radial de
// aplicaciones. El menu sigue abrandose con SUPER + SHIFT + M: este singleton
// solo agrega un disparador QML sin tocar shell.qml ni la config de Hyprland.
QtObject {
    signal toggleRequested()
    property bool menuOpen: false
}
