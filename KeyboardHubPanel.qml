import QtQuick
import "."

// Teclado en pantalla reducido al area del HubPanel circular. Conserva la
// logica real de KeyboardStore (layout, modificadores y uinput); cambia solo
// la forma: una rejilla compacta en vez del panel ancho del config anterior.
Item {
    id: root

    property var rows: [
        [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
        [16, 17, 18, 19, 20, 21, 22, 23, 24, 25],
        [30, 31, 32, 33, 34, 35, 36, 37, 38],
        [44, 45, 46, 47, 48, 49, 50, 51, 52],
        [57, 14, 28]
    ]
    property var mods: ["shift", "ctrl", "alt", "super", "caps", "symbols"]

    function labelFor(code) {
        if (code === 57) return "ESP"
        if (code === 14) return "⌫"
        if (code === 28) return "↵"
        return KeyboardStore.labelFor(code, KeyboardStore.displayLevel())
    }

    function press(code) {
        if (code === 14) KeyboardStore.action("backspace")
        else if (code === 28) KeyboardStore.action("enter")
        else KeyboardStore.pressCode(code)
    }

    function modState(name) {
        if (name === "shift") return KeyboardStore.shift
        if (name === "ctrl") return KeyboardStore.ctrl
        if (name === "alt") return KeyboardStore.alt
        if (name === "super") return KeyboardStore.superKey
        if (name === "caps") return KeyboardStore.caps
        return KeyboardStore.symbols
    }

    function modLabel(name) {
        if (name === "shift") return "SHIFT"
        if (name === "ctrl") return "CTRL"
        if (name === "alt") return "ALT"
        if (name === "super") return "SUPER"
        if (name === "caps") return "CAPS"
        return "123"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "TECLADO EN PANTALLA"
            font.family: Theme.fontDisplay
            font.pixelSize: 10
            color: Theme.textMuted
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !KeyboardStore.ready
            text: KeyboardStore.loadError || "CARGANDO LAYOUT…"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize8
            color: Theme.accentYellow
        }

        // Modificadores de un solo toque.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 3
            opacity: KeyboardStore.ready ? 1 : Theme.opacityDisabled

            Repeater {
                model: root.mods

                Rectangle {
                    width: 31
                    height: 20
                    radius: Theme.radius3
                    color: modMouse.containsMouse ? Theme.surfaceHover
                                                  : (root.modState(modelData) ? Theme.surfaceHighlight : Theme.surface)
                    border.width: 1
                    border.color: root.modState(modelData) ? Theme.glassBorderActive : Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: root.modLabel(modelData)
                        font.family: Theme.fontData
                        font.pixelSize: 6
                        color: root.modState(modelData) ? Theme.accentBlueBright : Theme.textSecondary
                    }

                    MouseArea {
                        id: modMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: KeyboardStore.toggleModifier(modelData)
                    }
                }
            }
        }

        // Filas de teclas. Las teclas sin leyenda se dejan vacias pero no
        // desaparecen, para no alterar la geometria del teclado.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 3
            opacity: KeyboardStore.ready ? 1 : Theme.opacityDisabled

            Repeater {
                model: root.rows

                Row {
                    property int rowIndex: index
                    spacing: 3

                    Repeater {
                        model: modelData

                        Rectangle {
                            property int code: modelData
                            width: parent.rowIndex === 4 && index === 0 ? 54 : 16
                            height: 22
                            radius: Theme.radius3
                            color: keyMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                            border.width: 1
                            border.color: Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: root.labelFor(code)
                                font.family: Theme.fontData
                                font.pixelSize: root.labelFor(code).length > 2 ? 5 : 7
                                color: Theme.textPrimary
                                elide: Text.ElideNone
                            }

                            MouseArea {
                                id: keyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.press(code)
                            }
                        }
                    }
                }
            }
        }
    }
}
