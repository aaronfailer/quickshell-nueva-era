import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// Circulo flotante que surge desde un boton del hub y queda por fuera del
// cuarto de circulo. La mask eliptica evita que el area transparente capture clics.
PanelWindow {
    id: root

    property string panelId: ""
    property string title: ""
    property string panelNamespace: "quickshell-nueva-era-panel"
    property int size: 250
    property real destX: 0
    property real destY: 0
    property real originX: 0
    property real originY: 0
    property bool opened: false
    property Component panelContent: null

    signal requestClose()

    property bool closing: false
    readonly property bool shown: root.opened || root.closing
    readonly property bool settled: root.opened && !root.closing

    visible: root.shown
    anchors.left: true
    margins.left: Math.max(0, Math.floor(root.destX - root.size / 2))
    anchors.top: true
    margins.top: Math.max(0, Math.floor(root.destY - root.size / 2))
    implicitWidth: root.size
    implicitHeight: root.size

    color: "transparent"
    focusable: false
    aboveWindows: false
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: root.panelNamespace

    mask: Region {
        shape: RegionShape.Ellipse
        item: root.shown ? content : null
    }

    onOpenedChanged: {
        if (root.opened) {
            root.closing = false
        } else {
            root.closing = true
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        interval: 280
        onTriggered: root.closing = false
    }

    Item {
        id: content
        width: root.size
        height: root.size
        x: root.settled ? 0 : (root.originX - root.destX)
        y: root.settled ? 0 : (root.originY - root.destY)
        scale: root.settled ? 1 : 0.14
        opacity: root.settled ? 1 : 0

        Behavior on x {
            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: 320; easing.type: Easing.OutBack }
        }
        Behavior on opacity {
            NumberAnimation { duration: 240 }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.glassFill
            border.width: Theme.glassBorderWidth
            border.color: Theme.glassBorder
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: width / 2
            color: "transparent"
            border.width: Theme.glassHairlineWidth
            border.color: Theme.glassInnerLine
        }

        Text {
            anchors.top: parent.top
            anchors.topMargin: 12
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title.toUpperCase()
            font.family: Theme.fontDisplay
            font.pixelSize: 11
            color: Theme.accent
        }

        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 16
            width: 18
            height: 18
            radius: 9
            color: closeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
            Text {
                anchors.centerIn: parent
                text: "×"
                font.family: Theme.fontIcons
                font.pixelSize: 15
                color: Theme.textSecondary
            }
            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.requestClose()
            }
        }

        Loader {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.topMargin: 28
            anchors.bottomMargin: 12
            sourceComponent: root.panelContent
        }
    }
}
