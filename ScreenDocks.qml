import QtQuick
import Quickshell
import "."

// Un dock por monitor, igual que antes. Al lado se instancia la bandeja de
// apps en segundo plano: es una capa propia (no puede vivir dentro del dock)
// y se crea despues para quedar por encima en la franja de chips.
Scope {
    Variants {
        model: Quickshell.screens

        delegate: Component {
            Scope {
                required property var modelData

                // Menu contextual de la bandeja: se abre arriba del icono.
                property var trayMenu: TrayMenu { screen: modelData }

                AppDock {
                    screen: modelData
                }

                DockTray {
                    screen: modelData
                    menu: trayMenu
                }
            }
        }
    }

    // Reloj centro superior: capa propia, una sola vez (no por monitor).
    TopClock {}

    // Proyeccion holografica disparada desde el reloj. Capa propia, una sola
    // vez; se mantiene viva por referencia sin tocar shell.qml.
    property var holoPanel: HoloPanel {}

    // Seis botones macizos en la barra superior: cinco mini hologramas y la
    // lista de workspaces, que ahora se abre desde el riel.
    property var topWidgetRail: TopWidgetRail {}
    property var holoMiniPanel: HoloMiniPanel {}
    property var workspaceList: WorkspaceList {}

    // Panel de apagado sobre el deck: vive en overlay para no quedar tras las
    // ventanas, igual que el dock y su bandeja.
    property var dockPowerPanel: DockPowerPanel {}

    // Hub espejo en la esquina superior derecha: una sola vez. Al clic abre el
    // menu radial de aplicaciones (MenuBridge), sin instanciar otro AppMenu.
    TopRightHub {}

    // Tercer cuerpo celeste: media luna asomando bajo el marco del reloj.
    property var voidButton: VoidButton {}

    // Transicion fullscreen de wallpaper. Se crea al final para quedar por
    // encima del resto de capas; mientras esta inactiva no recibe input.
    property var wallpaperTransition: WallpaperTransition {}

    // Aviso del iman de bordes: panel de primer nivel (Scope -> shell.qml) para
    // que Quickshell lo registre como capa Wayland propia. El estado viaja por
    // SnapState y solo vive mientras dura el arrastre.
    SnapHint {
        hintRect: SnapState.hintRect
        corner: SnapState.corner
        active: SnapState.active
    }
}
