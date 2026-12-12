pragma Singleton
import QtQuick

// Puente entre el reloj y el panel holografico. Vive aca para no tocar
// shell.qml: el reloj llama a toggle() y la capa nueva sigue este estado.
QtObject {
    id: root

    property bool open: false

    function show() { root.open = true }
    function close() { root.open = false }
    function toggle() { root.open = !root.open }
}
