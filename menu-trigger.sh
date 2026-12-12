#!/usr/bin/env bash
# Disparador del menu radial. Lo llama el bind SUPER + SHIFT + M de hyprland.lua.
# Quickshell vigila este archivo con FileView y abre/cierra el menu en cada
# cambio de contenido. Se escribe un timestamp para que siempre cambie.
set -u

dir='/tmp/opencode/nueva-era'
mkdir -p "$dir"
printf '%s\n' "$(date +%s%N)" > "$dir/menu.trigger"
