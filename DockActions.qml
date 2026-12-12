pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Logica de minimizar/restaurar adaptada de TaskActions.qml del config default.
// Se copia aca (en vez de importarse) para no acoplar nueva-era con el proyecto
// predeterminado. Hyprland >= 0.57 usa config Lua: los dispatchers viejos
// (movetoworkspacesilent) ya no existen y se usa tag + special workspace.
QtObject {
    id: root

    readonly property string minimizeTag: "minimized"
    readonly property string minimizeWorkspace: "special:minimized"

    // Algunos .desktop anuncian un icono que el tema no tiene (nemo usa
    // system-file-manager, ausente en Gruvbox-Breeze y en hicolor). Estos alias
    // se prueban ANTES del lookup y comparten AppDock y DockTray.
    readonly property var iconAliases: ({
        "nemo": "nemo",
        "org.nemo.Nemo": "nemo",
        "nemo.desktop": "nemo",
        "nemo-file-manager": "nemo"
    })

    // Resolver comun de iconos: alias -> DesktopEntries -> quitar .exe / wine ->
    // ultimo segmento de la classe en minusculas -> nombre de la clase.
    function iconForClass(cls) {
        if (!cls) return ""
        const key = String(cls)
        if (root.iconAliases[key]) return root.iconAliases[key]

        var entry = DesktopEntries.heuristicLookup(key)
        if (entry && entry.icon) return entry.icon

        const stripped = key.replace(/\.exe$/i, "")
        if (stripped !== key) {
            if (root.iconAliases[stripped]) return root.iconAliases[stripped]
            entry = DesktopEntries.heuristicLookup(stripped)
            if (entry && entry.icon) return entry.icon
            entry = DesktopEntries.heuristicLookup("wine-" + stripped.toLowerCase())
            if (entry && entry.icon) return entry.icon
        }

        const last = stripped.split(".").pop().toLowerCase()
        if (last && last !== key) {
            if (root.iconAliases[last]) return root.iconAliases[last]
            entry = DesktopEntries.heuristicLookup(last)
            if (entry && entry.icon) return entry.icon
            return last
        }
        return stripped || key
    }

    // Las direcciones pueden venir como "0x...", "address:0x..." o sin prefijo.
    // Se normalizan para comparar y para armar el argumento de los dispatchers.
    function keyOf(client) {
        if (!client || !client.address) return ""
        return String(client.address)
            .replace(/^address:/, "")
            .replace(/^0x/, "")
            .toLowerCase()
    }

    function dispatchAddress(client) {
        return "address:0x" + keyOf(client)
    }

    function raw(client) {
        return client && client.lastIpcObject ? client.lastIpcObject : {}
    }

    function hasTag(client, tag) {
        const tags = raw(client).tags
        if (!tags) return false
        for (var i = 0; i < tags.length; i++) {
            if (tags[i] === tag) return true
        }
        return false
    }

    function isMinimized(client) {
        if (!client) return false
        if (client.workspace && client.workspace.name === minimizeWorkspace) return true
        return hasTag(client, minimizeTag)
    }

    function minimize(client) {
        const addr = dispatchAddress(client)
        if (!Hyprland.usingLua) {
            Hyprland.dispatch("movetoworkspacesilent 99," + addr)
            return
        }

        // window.tag es toggle: solo etiquetamos si aun no lo esta.
        if (!hasTag(client, minimizeTag)) {
            Hyprland.dispatch('hl.dsp.window.tag({ tag = "' + minimizeTag
                + '", window = "' + addr + '" })')
        }
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "'
            + minimizeWorkspace + '", follow = false, window = "' + addr + '" })')
    }

    // cursorX/cursorY son la posicion del cursor justo antes de restaurar.
    // Hyprland no permite enfocar una ventana sin warpear el mouse (no hay flag
    // por dispatch; `cursor.no_warps` es global), asi que hacemos el move normal
    // para que la ventana reciba el foco y devolvemos el cursor a su sitio en
    // el mismo batch de dispatches. El resultado final: ventana activa + mouse
    // exactamente donde estaba.
    function restore(client, cursorX, cursorY) {
        const addr = dispatchAddress(client)
        const hasCursor = cursorX !== undefined && cursorY !== undefined
            && cursorX >= 0 && cursorY >= 0

        if (!Hyprland.usingLua) {
            const ws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
            Hyprland.dispatch("movetoworkspacesilent " + ws + "," + addr)
            Hyprland.dispatch("focuswindow " + addr)
            if (hasCursor) Hyprland.dispatch("movecursor " + cursorX + " " + cursorY)
            return
        }

        Hyprland.dispatch('hl.dsp.window.move({ workspace = hl.get_active_workspace(), window = "'
            + addr + '" })')
        Hyprland.dispatch('hl.dsp.window.clear_tags({ window = "' + addr + '" })')
        if (hasCursor) {
            Hyprland.dispatch('hl.dsp.cursor.move({ x = ' + cursorX + ', y = ' + cursorY + ' })')
        }
    }
}
