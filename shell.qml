// Proyecto "nueva-era". Ver README.md antes de tocar el switch con el config default.
//@ pragma UseQApplication
import Quickshell
import "."

Scope {
    SwitchPanel {
        id: switchPanel
    }

    // Experimento: dock de aplicaciones abajo al centro de cada pantalla.
    // Ver README.md. Comentar esta linea para desactivarlo.
    ScreenDocks {
        id: screenDocks
    }

    // Experimento: menu radial de aplicaciones (bind SUPER + SHIFT + M).
    // Ver README.md. El bind vive en ~/.config/hypr/hyprland.lua.
    AppMenu {
        id: appMenu
    }

    // Experimento: hub superior (reloj, clima, musica, sistema, agenda, notas).
    // Ver README.md. No depende del dock ni del menu radial.
    TopHub {
        id: topHub
    }
}
