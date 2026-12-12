# Quickshell Nueva Era

Tema/shell para **Hyprland** construido con **Quickshell** (Wayland), estilo "Holo/Hub" con dock, paneles y live wallpaper.

## Qué incluye

- **HoloPanel / HoloBar**: panel principal con tarjetas (clima, calendario, media, stats).
- **AppDock / DockTray**: dock de apps con acciones, tray y panel de energía.
- **Hub panels**: Bluetooth, teclado, media, calendario, almacenamiento.
- **Live wallpaper** (mpvpaper) vinculado al perfil.
- **Scripts**: control de stream (Sunshine/Tailscale), teclado, gamepad DS4, actualización/limpieza del sistema, thumbs de workspaces.

## Requisitos

- Arch Linux (o derivado con `pacman`; se recomienda `paru`/`yay` para AUR)
- Hyprland (Wayland)
- Quickshell
- PipeWire + WirePlumber
- NetworkManager, BlueZ

## Instalación (Arch Linux puro)

```bash
git clone https://github.com/aaronfailer/quickshell-nueva-era.git ~/.config/quickshell-nueva-era
cd ~/.config/quickshell-nueva-era
./install.sh
```

El instalador:
- instala dependencias (pacman/AUR),
- configura idioma del sistema (locale) y teclado (latam/argentino),
- despliega la configuración base necesaria,
- enlaza el perfil en `~/.config/quickshell`.

Reiniciá sesión Hyprland o ejecutá `quickshell`.

## Notas

- `live-wallpaper.sh` usa `mpvpaper` y rutas de video/monitor; ajustá las variables al inicio del script (`VIDEO`, `SUN_VIDEO`, `MOON_VIDEO`, `MONITOR`, `MPVPAPER`) según tu equipo.
- Algunos scripts (stream/Sunshine/Tailscale) son opcionales: solo funcionan si instalás esos servicios.
