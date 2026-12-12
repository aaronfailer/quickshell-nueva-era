#!/usr/bin/env bash
# Shared defaults for quickshell-nueva-era scripts.
# User overrides: ~/.config/quickshell-nueva-era/local.conf

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

PROFILE_DIR="${PROFILE_DIR:-$HOME/.config/quickshell-nueva-era}"
# Allow running from repo checkout
if [ ! -d "$PROFILE_DIR" ] && [ -d "$HOME/.config/quickshell-nueva-era" ]; then
  PROFILE_DIR="$HOME/.config/quickshell-nueva-era"
fi

# Local overrides (generated/edited by user or install.sh)
LOCAL_CONF="$PROFILE_DIR/local.conf"
if [ -f "$LOCAL_CONF" ]; then
  # shellcheck disable=SC1090
  . "$LOCAL_CONF"
fi

detect_monitor() {
  local m
  m=$(hyprctl -j monitors 2>/dev/null | python3 -c 'import sys,json
try:
  d=json.load(sys.stdin)
  for x in d:
    if x.get("focused"): print(x.get("name","")); raise SystemExit
  print(d[0].get("name","") if d else "")
except Exception:
  pass
' 2>/dev/null || true)
  echo "${m:-DP-1}"
}

MONITOR="${MONITOR:-$(detect_monitor)}"
MPVPAPER="${MPVPAPER:-$(command -v mpvpaper 2>/dev/null || echo "$HOME/.local/bin/mpvpaper")}"
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Videos/Wallpapers}"
VIDEO="${VIDEO:-$WALLPAPER_DIR/monochrome-midnight-horizon-stars-moewalls-com.mp4}"
SUN_VIDEO="${SUN_VIDEO:-$WALLPAPER_DIR/green-tree-moewalls-com.mp4}"
MOON_VIDEO="${MOON_VIDEO:-$WALLPAPER_DIR/peaceful-meadow-moewalls-com.mp4}"
STATIC_WALLPAPER="${STATIC_WALLPAPER:-$HOME/Wallpapers/Wallpaper-imagen/darktheme.jpg}"
LOGDIR="${LOGDIR:-/tmp/opencode/nueva-era}"
mkdir -p "$LOGDIR" "$WALLPAPER_DIR" 2>/dev/null || true
