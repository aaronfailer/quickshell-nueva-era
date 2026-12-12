#!/usr/bin/env bash
set -e

echo "╔══════════════════════════════════════════════════════════╗"
echo "║       Quickshell Nueva Era - Installer                 ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""
echo "Select language / Seleccione idioma:"
echo "  1) English"
echo "  2) Español"
echo -n "> "
read -r lang_choice
case "$lang_choice" in
  2|es|ES) LANG=es ;;
  *) LANG=en ;;
esac

msg() { if [ "$LANG" = "es" ]; then echo "$1"; else echo "$2"; fi; }
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

msg "==> Detectando sistema..." "==> Detecting system..."
if [ -f /etc/os-release ]; then . /etc/os-release; echo "  Distro: ${ID:-unknown}"; fi

PKGMGR=""
if command -v paru &>/dev/null; then PKGMGR=paru
elif command -v yay &>/dev/null; then PKGMGR=yay
elif command -v pacman &>/dev/null; then PKGMGR=pacman
else
  echo "ERROR: No se encontró pacman/paru/yay. Este instalador es para Arch Linux."
  exit 1
fi
echo "  Package manager: $PKGMGR"

# ── Locale & keyboard ─────────────────────────────────────────
echo ""
msg "==> Idioma del sistema y teclado" "==> System language and keyboard"
if [ "$LANG" = "es" ]; then
  echo "  1) Español Argentina (es_AR.UTF-8) + teclado Latinoamericano (latam) [recomendado]"
  echo "  2) Español Latinoamérica (es_MX.UTF-8) + teclado Latinoamericano (latam)"
  echo "  3) Español España (es_ES.UTF-8) + teclado Español (es)"
  echo "  4) English (en_US.UTF-8) + US keyboard (us)"
  echo "  5) Omitir / configurar manualmente"
  echo -n "  Elegir [1-5]: "
else
  echo "  1) Spanish Argentina (es_AR.UTF-8) + Latin American keyboard (latam) [recommended]"
  echo "  2) Spanish Latin America (es_MX.UTF-8) + Latin American keyboard (latam)"
  echo "  3) Spanish Spain (es_ES.UTF-8) + Spanish keyboard (es)"
  echo "  4) English (en_US.UTF-8) + US keyboard (us)"
  echo "  5) Skip / configure manually"
  echo -n "  Choose [1-5]: "
fi
read -r locale_choice
case "$locale_choice" in
  2) SYS_LOCALE="es_MX.UTF-8"; KB_LAYOUT="latam" ;;
  3) SYS_LOCALE="es_ES.UTF-8"; KB_LAYOUT="es" ;;
  4) SYS_LOCALE="en_US.UTF-8"; KB_LAYOUT="us" ;;
  5) SYS_LOCALE=""; KB_LAYOUT="" ;;
  *) SYS_LOCALE="es_AR.UTF-8"; KB_LAYOUT="latam" ;;
esac
[ -n "$SYS_LOCALE" ] && echo "  -> Locale: $SYS_LOCALE | Teclado: $KB_LAYOUT"

# ── Packages ──────────────────────────────────────────────────
REQUIRED_PKGS=(
  # Core Wayland + compositor + shell
  hyprland hyprpaper xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  xdg-desktop-portal qt5-wayland qt6-wayland wayland
  quickshell
  # Audio / video
  pipewire wireplumber pipewire-pulse pipewire-alsa pipewire-jack gst-plugin-pipewire
  pavucontrol playerctl ffmpeg mpv imagemagick
  # Network / bluetooth
  networkmanager network-manager-applet bluez bluez-utils
  # Utilities used by widgets/scripts
  jq curl socat git base-devel python python-gobject python-pip
  wl-clipboard cliphist grim slurp wf-recorder wtype
  brightnessctl upower libnotify
  kitty fuzzel tmux foot
  unzip zip tar
  # Fonts / icons
  ttf-jetbrains-mono-nerd ttf-firacode-nerd noto-fonts noto-fonts-emoji ttf-dejavu
  # System / auth
  polkit polkit-gnome sudo xdg-utils xdg-user-dirs
)

OPTIONAL_PKGS=(
  mpvpaper
  tailscale
  sunshine
  flatpak
  btop
  fastfetch
  wf-recorder
)

AUR_PKGS=(
  wl-clip-persist-git
)

echo ""
msg "==> Paquetes a instalar (stack completo Hyprland/Quickshell/Wayland)" "==> Packages to install (full Hyprland/Quickshell/Wayland stack)"
printf '    - %s\n' "${REQUIRED_PKGS[@]}"
echo ""
msg "  Opcionales/AUR:" "  Optional/AUR:"
printf '    - %s\n' "${OPTIONAL_PKGS[@]}" "${AUR_PKGS[@]}"
echo ""
if [ "$LANG" = "es" ]; then echo -n "  ¿Instalar paquetes? [S/n] "; else echo -n "  Install packages? [Y/n] "; fi
read -r ans
if [ "$ans" != "n" ] && [ "$ans" != "N" ]; then
  msg "==> Instalando paquetes..." "==> Installing packages..."
  # Update keyring/db first (best effort)
  sudo pacman -Sy --noconfirm archlinux-keyring 2>/dev/null || true
  for p in "${REQUIRED_PKGS[@]}"; do
    if pacman -Si "$p" &>/dev/null 2>&1 || $PKGMGR -Si "$p" &>/dev/null 2>&1; then
      $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  ! no se pudo instalar: $p"
    else
      echo "  - no disponible en repos: $p (se omite)"
    fi
  done
  for p in "${OPTIONAL_PKGS[@]}"; do
    $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  - opcional no instalado: $p"
  done
  if [ "$PKGMGR" = "paru" ] || [ "$PKGMGR" = "yay" ]; then
    for p in "${AUR_PKGS[@]}"; do
      $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  - AUR no instalado: $p"
    done
  else
    echo "  (Instalá paru/yay para paquetes AUR: ${AUR_PKGS[*]})"
  fi
else
  msg "  Saltando instalación de paquetes." "  Skipping package installation."
fi

# ── Create required paths ─────────────────────────────────────
echo ""
msg "==> Creando rutas necesarias..." "==> Creating required paths..."
mkdir -p "$HOME/.config/quickshell-nueva-era"
mkdir -p "$HOME/.config/hypr/scripts"
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/Wallpapers/Wallpaper-imagen"
mkdir -p "$HOME/Videos/Wallpapers"
mkdir -p "$HOME/.local/state/quickshell"
mkdir -p "/tmp/opencode/nueva-era"
xdg-user-dirs-update 2>/dev/null || true
echo "  ✓ Rutas creadas"

# ── Local config (paths) ──────────────────────────────────────
LOCAL_CONF="$SCRIPT_DIR/local.conf"
if [ ! -f "$LOCAL_CONF" ]; then
  DETECTED_MONITOR="DP-1"
  if command -v hyprctl &>/dev/null; then
    DETECTED_MONITOR=$(hyprctl -j monitors 2>/dev/null | python3 -c 'import sys,json
try:
 d=json.load(sys.stdin)
 for x in d:
  if x.get("focused"):
   print(x.get("name","DP-1")); raise SystemExit
 print(d[0].get("name","DP-1") if d else "DP-1")
except Exception:
 print("DP-1")' 2>/dev/null || echo "DP-1")
  fi
  cat > "$LOCAL_CONF" <<CONF
# Config local de quickshell-nueva-era (generado por install.sh)
# Editá esto si cambiás monitor o ubicación de videos/wallpapers.
MONITOR="${DETECTED_MONITOR}"
WALLPAPER_DIR="$HOME/Videos/Wallpapers"
VIDEO="$HOME/Videos/Wallpapers/monochrome-midnight-horizon-stars-moewalls-com.mp4"
SUN_VIDEO="$HOME/Videos/Wallpapers/green-tree-moewalls-com.mp4"
MOON_VIDEO="$HOME/Videos/Wallpapers/peaceful-meadow-moewalls-com.mp4"
STATIC_WALLPAPER="$HOME/Wallpapers/Wallpaper-imagen/darktheme.jpg"
MPVPAPER="$(command -v mpvpaper 2>/dev/null || echo "$HOME/.local/bin/mpvpaper")"
CONF
  echo "  ✓ local.conf creado (monitor: $DETECTED_MONITOR)"
else
  echo "  ✓ local.conf ya existe (no se sobreescribe)"
fi

# ── Apply locale/keyboard ─────────────────────────────────────
if [ -n "$SYS_LOCALE" ]; then
  msg "==> Aplicando locale..." "==> Applying locale..."
  if [ -f /etc/locale.gen ]; then
    sudo sed -i "s/^#\(${SYS_LOCALE}.*\)/\1/" /etc/locale.gen 2>/dev/null || true
    grep -q "^${SYS_LOCALE}" /etc/locale.gen || echo "${SYS_LOCALE} UTF-8" | sudo tee -a /etc/locale.gen >/dev/null
    sudo locale-gen 2>/dev/null || true
  fi
  echo "LANG=${SYS_LOCALE}" | sudo tee /etc/locale.conf >/dev/null
  command -v localectl &>/dev/null && sudo localectl set-locale "LANG=${SYS_LOCALE}" 2>/dev/null || true
  echo "  ✓ Locale: $SYS_LOCALE"
fi

if [ -n "$KB_LAYOUT" ]; then
  msg "==> Aplicando teclado..." "==> Applying keyboard layout..."
  command -v localectl &>/dev/null && sudo localectl set-x11-keymap "$KB_LAYOUT" 2>/dev/null || true
  command -v localectl &>/dev/null && sudo localectl set-keymap "$KB_LAYOUT" 2>/dev/null || true
  for conf in "$HOME/.config/hypr/hyprland.conf" "$HOME/.config/hypr/hyprland.lua"; do
    if [ -f "$conf" ]; then
      sed -i "s/\(kb_layout[[:space:]]*=\).*/\1 ${KB_LAYOUT}/" "$conf" 2>/dev/null || true
      sed -i "s/kb_layout[[:space:]]*=[[:space:]]*\"[^\"]*\"/kb_layout = \"${KB_LAYOUT}\"/" "$conf" 2>/dev/null || true
    fi
  done
  echo "  ✓ Teclado: $KB_LAYOUT"
fi

# ── Enable services ───────────────────────────────────────────
msg "==> Habilitando servicios..." "==> Enabling services..."
sudo systemctl enable --now NetworkManager 2>/dev/null || true
sudo systemctl enable --now bluetooth 2>/dev/null || true
# user services
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || true
echo "  ✓ Servicios base habilitados"

# ── Link config ───────────────────────────────────────────────
QS_TARGET="$HOME/.config/quickshell"
if [ "$SCRIPT_DIR" != "$QS_TARGET" ]; then
  echo ""
  msg "==> Vinculando config de Quickshell..." "==> Linking Quickshell config..."
  mkdir -p "$(dirname "$QS_TARGET")"
  if [ -e "$QS_TARGET" ] && [ ! -L "$QS_TARGET" ]; then
    mv "$QS_TARGET" "${QS_TARGET}.bak-$(date +%Y%m%d%H%M%S)"
    echo "  Backup del config anterior creado."
  fi
  ln -sfn "$SCRIPT_DIR" "$QS_TARGET"
  echo "  ✓ $QS_TARGET -> $SCRIPT_DIR"
fi

# ── Fix hardcoded user paths in QML/scripts (portability) ───
msg "==> Ajustando rutas al usuario actual..." "==> Adjusting paths for current user..."
# Replace hardcoded /home/aaronfailer with actual $HOME in text files
while IFS= read -r -d '' f; do
  if grep -q "/home/aaronfailer" "$f" 2>/dev/null; then
    sed -i "s|/home/aaronfailer|$HOME|g" "$f"
  fi
done < <(find "$SCRIPT_DIR" -type f \( -name '*.qml' -o -name '*.sh' -o -name '*.py' -o -name '*.conf' -o -name '*.json' -o -name '*.service' -o -name '*.desktop' \) -print0 2>/dev/null)

# ── Permissions ───────────────────────────────────────────────
chmod +x "$SCRIPT_DIR"/*.sh 2>/dev/null || true
chmod +x "$SCRIPT_DIR"/scripts/*.sh 2>/dev/null || true
chmod +x "$SCRIPT_DIR"/scripts/*.py 2>/dev/null || true

# ── DS4 lightbar udev rule ────────────────────────────────────
if [ -f "$SCRIPT_DIR/scripts/99-playstation-leds.rules" ]; then
  sudo install -m 0644 "$SCRIPT_DIR/scripts/99-playstation-leds.rules" /etc/udev/rules.d/99-playstation-leds.rules 2>/dev/null || true
  sudo udevadm control --reload-rules 2>/dev/null || true
fi

# ── Hyprland autostart hint (non-destructive) ────────────────
HYPR_CONF="$HOME/.config/hypr/hyprland.conf"
if [ -f "$HYPR_CONF" ]; then
  grep -q "quickshell" "$HYPR_CONF" 2>/dev/null || echo "exec-once = quickshell" >> "$HYPR_CONF"
  grep -q "polkit" "$HYPR_CONF" 2>/dev/null || echo "exec-once = /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1" >> "$HYPR_CONF"
fi

# ── Verification ──────────────────────────────────────────────
echo ""
msg "==> Verificación" "==> Verification"
MISSING=0
for cmd in quickshell hyprctl pipewire wpctl nmcli bluetoothctl jq python; do
  if command -v "$cmd" &>/dev/null; then echo "  ✓ $cmd"; else echo "  ✗ falta: $cmd"; MISSING=1; fi
done
[ -f "$LOCAL_CONF" ] && echo "  ✓ local.conf" || { echo "  ✗ falta local.conf"; MISSING=1; }
[ -d "$HOME/Videos/Wallpapers" ] && echo "  ✓ ~/Videos/Wallpapers" || true

echo ""
if [ "$MISSING" -eq 0 ]; then
  msg "==> Instalación completa." "==> Installation complete."
else
  msg "==> Instalación terminada con faltantes (revisá arriba)." "==> Install finished with missing items (see above)."
fi
echo ""
msg "Notas importantes:" "Important notes:"
echo "  - Config local de rutas/monitor: $LOCAL_CONF"
echo "  - Poné tus videos en: $HOME/Videos/Wallpapers/ (o ajustá rutas en local.conf)"
echo "  - Si no hay mpvpaper/video, el shell igual funciona (solo no habrá live wallpaper)."
echo "  - Reiniciá sesión Hyprland o ejecutá: quickshell"
