pragma Singleton
import QtQuick

// Puente minimo entre WindowControls y el panel de aviso del iman. Un
// PanelWindow hijo de otro PanelWindow no se registra como capa Wayland
// propia, por eso el aviso vive en TopHub (primer nivel) y el estado se
// comparte por aca. No guarda preferencias: solo el gesto actual.
QtObject {
    property rect hintRect: Qt.rect(0, 0, 0, 0)
    property bool corner: false
    property bool active: false
}
