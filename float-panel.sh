#!/usr/bin/env bash
# Hyprland (config Lua) no pone flotantes por defecto las FloatingWindow de
# Quickshell: quedan mosaqueadas y con el tamano por defecto. Este script,
# llamado desde SwitchPanel.qml al conectar la ventana, la pone flotante,
# le da el tamano del panel y la centra en el monitor.
set -u

title='nueva-era - volver a mi config'
log='/tmp/opencode/nueva-era/switch.log'

for _ in $(seq 1 50); do
  if hyprctl clients 2>/dev/null | grep -qF "title: $title"; then break; fi
  sleep 0.1
done

setup() {
  hyprctl eval "local ws = hl.get_windows({ class = \"org.quickshell\" }); for _, w in ipairs(ws) do if w.title == \"$title\" then hl.dispatch(hl.dsp.window.float({ action = \"set\", window = w })) end end" >> "$log" 2>&1
  sleep 0.2
  hyprctl eval "local ws = hl.get_windows({ class = \"org.quickshell\" }); for _, w in ipairs(ws) do if w.title == \"$title\" then hl.dispatch(hl.dsp.window.resize({ x = 260, y = 96, window = w })); hl.dispatch(hl.dsp.window.center({ window = w })) end end" >> "$log" 2>&1
}

setup
