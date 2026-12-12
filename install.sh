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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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
  qt5-wayland qt6-wayland wayland wlroots
  quickshell
  # Audio
  pipewire wireplumber pipewire-pulse pipewire-alsa pipewire-jack
  pavucontrol playerctl
  # Network / bluetooth
  networkmanager bluez bluez-utils
  # Utilities used by widgets/scripts
  jq curl socat git base-devel
  wl-clipboard cliphist grim slurp wf-recorder
  brightnessctl upower libnotify
  python python-gobject
  imagemagick ffmpeg
  kitty fuzzel
  tmux
  # Fonts
  ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji ttf-dejavu
  # System
  polkit polkit-gnome
  xdg-utils xdg-user-dirs
  sudo
)

OPTIONAL_PKGS=(
  mpvpaper
  tailscale
  sunshine
  flatpak
  btop
  fastfetch
)

AUR_PKGS=(
  wl-clip-persist-git
)

echo ""
msg "==> Paquetes a instalar (base + Hyprland + Quickshell + Wayland)" "==> Packages to install (base + Hyprland + Quickshell + Wayland)"
printf '    - %s\n' "${REQUIRED_PKGS[@]}"
echo ""
msg "  Opcionales:" "  Optional:"
printf '    - %s\n' "${OPTIONAL_PKGS[@]}" "${AUR_PKGS[@]}"
echo ""
if [ "$LANG" = "es" ]; then echo -n "  ¿Instalar paquetes? [S/n] "; else echo -n "  Install packages? [Y/n] "; fi
read -r ans
if [ "$ans" != "n" ] && [ "$ans" != "N" ]; then
  msg "==> Instalando paquetes..." "==> Installing packages..."
  # Install required (ignore missing ones individually to be resilient)
  for p in "${REQUIRED_PKGS[@]}"; do
    if $PKGMGR -Si "$p" &>/dev/null 2>&1; then
      sudo $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  ! no se pudo instalar $p"
    else
      echo "  - $p (no encontrado en repos, omitiendo)"
    fi
  done
  # Optional
  for p in "${OPTIONAL_PKGS[@]}"; do
    if $PKGMGR -Si "$p" &>/dev/null 2>&1; then
      $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  - opcional no instalado: $p"
    else
      echo "  - opcional no disponible: $p"
    fi
  done
  # AUR
  if [ "$PKGMGR" = "paru" ] || [ "$PKGMGR" = "yay" ]; then
    for p in "${AUR_PKGS[@]}"; do
      $PKGMGR -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "  - AUR no instalado: $p"
    fi
  else
    echo "  (AUR: instala paru/yay para paquetes AUR como wl-clip-persist-git)"
  fi
else
  msg "  Saltando instalación de paquetes." "  Skipping package installation."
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
  # Patch hyprland config if present
  for conf in "$HOME/.config/hypr/hyprland.conf" "$HOME/.config/hypr/hyprland.lua"; do
    if [ -f "$conf" ]; then
      if grep -q "kb_layout" "$conf"; then
        sed -i "s/\(kb_layout[[:space:]]*=\).*/\1 ${KB_LAYOUT}/" "$conf" 2>/dev/null || true
        sed -i "s/kb_layout[[:space:]]*=[[:space:]]*\"[^\"]*\"/kb_layout = \"${KB_LAYOUT}\"/" "$conf" 2>/dev/null || true
      fi
    fi
  done
  echo "  ✓ Teclado: $KB_LAYOUT"
fi

# ── Enable services ───────────────────────────────────────────
msg "==> Habilitando servicios..." "==> Enabling services..."
sudo systemctl enable --now NetworkManager 2>/dev/null || true
sudo systemctl enable --now bluetooth 2>/dev/null || true
echo "  ✓ NetworkManager y bluetooth habilitados (si estaban disponibles)"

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

# ── Permissions ───────────────────────────────────────────────
chmod +x "$SCRIPT_DIR"/*.sh 2>/dev/null || true
chmod +x "$SCRIPT_DIR"/scripts/*.sh 2>/dev/null || true
chmod +x "$SCRIPT_DIR"/scripts/*.py 2>/dev/null || true

# ── DS4 lightbar udev rule ────────────────────────────────────
if [ -f "$SCRIPT_DIR/scripts/99-playstation-leds.rules" ]; then
  echo ""
  msg "==> Regla udev para lightbar de DualShock 4..." "==> DS4 lightbar udev rule..."
  sudo install -m 0644 "$SCRIPT_DIR/scripts/99-playstation-leds.rules" /etc/udev/rules.d/99-playstation-leds.rules 2>/dev/null || \
    echo "  (no se pudo instalar regla udev automáticamente; ver scripts/99-playstation-leds.rules)"
  sudo udevadm control --reload-rules 2>/dev/null || true
fi

# ── Hyprland autostart hint ───────────────────────────────────
echo ""
msg "==> Listo." "==> Done."
echo ""
msg "Notas importantes:" "Important notes:"
echo "  - $( [ "$LANG" = es ] && echo "Asegurate de tener una config de Hyprland en ~/.config/hypr/ y agregar:" || echo "Make sure you have a Hyprland config in ~/.config/hypr/ and add:" )"
echo "      exec-once = quickshell"
echo "  - $( [ "$LANG" = es ] && echo "Ajustá rutas/monitor en live-wallpaper.sh (VIDEO, MONITOR, MPVPAPER) para tu equipo." || echo "Adjust paths/monitor in live-wallpaper.sh (VIDEO, MONITOR, MPVPAPER) for your machine." )"
echo "  - $( [ "$LANG" = es ] && echo "Si usás Sunshine/Tailscale, los scripts están en scripts/." || echo "If you use Sunshine/Tailscale, scripts are in scripts/." )"
echo ""
msg "Reiniciá Hyprland o cerrá sesión y volvé a entrar." "Restart Hyprland or log out and back in."
