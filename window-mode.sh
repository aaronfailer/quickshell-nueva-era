#!/usr/bin/env bash
# Modo "Windows" atado a nueva-era: mientras corre este Quickshell, el layout
# es floating (no el collage de dwindle), el resize por borde esta activo y las
# ventanas que ya estaban abiertas se flotan. Al volver a la config default se
# restauran las keywords y el estado float anterior.
# Lo lanza TopHub.qml (Component.onCompleted) con Quickshell.execDetached.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$SCRIPT_DIR/scripts/profile-env.sh"
LOGDIR="/tmp/opencode/nueva-era"
LOCK="$LOGDIR/window-mode.lock"
STATE="$LOGDIR/window-mode.state"
LOG="$LOGDIR/window-mode.log"

mkdir -p "$LOGDIR"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }

export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

running() {
    pgrep -f "quickshell --no-detailed-logs -p $PROFILE_DIR" >/dev/null 2>&1
}

# No hace nada si nueva-era no esta corriendo (evita aplicar floating a la
# config default por un manager huerfano).
if ! running; then
    exit 0
fi

# Instancia unica, igual que live-wallpaper.sh: Quickshell puede recargar el
# QML y volver a disparar Component.onCompleted. El manager nuevo se retira;
# nunca se mata al anterior.
if ! mkdir "$LOCK" 2>/dev/null; then
    lockpid=""
    [ -f "$LOCK/pid" ] && lockpid="$(cat "$LOCK/pid" 2>/dev/null || true)"
    if [ -n "$lockpid" ] && kill -0 "$lockpid" 2>/dev/null; then
        log "ya hay un manager de ventanas activo (pid $lockpid), salgo"
        exit 0
    fi
    log "lock de ventanas huerfano, lo tomo"
    rm -rf "$LOCK"
    mkdir "$LOCK" 2>/dev/null || exit 0
fi
echo "$$" > "$LOCK/pid"

get_opt() {
    # getoption devuelve p. ej. "str: dwindle" / "bool: false" / "int: 15".
    hyprctl getoption "$1" 2>/dev/null | awk -v k="$2:" '$1 == k { print $2; exit }'
}

DONE=0
FLOAT_ADDRS=()

cleanup() {
    trap - TERM INT EXIT
    [ "$DONE" -eq 1 ] && return
    DONE=1

    local layout="dwindle" resize="false" grab="15" key value addr
    if [ -f "$STATE" ]; then
        while IFS='=' read -r key value; do
            case "$key" in
                layout) [ -n "$value" ] && layout="$value" ;;
                resize) [ -n "$value" ] && resize="$value" ;;
                grab)   [ -n "$value" ] && grab="$value" ;;
                float)  [ -n "$value" ] && FLOAT_ADDRS+=("$value") ;;
            esac
        done < "$STATE"
    fi

    log "restaurando layout=$layout resize_on_border=$resize grab=$grab"
    # El config provider es Lua: hyprctl keyword no aplica aca ("unknown
    # request"). La forma soportada es eval + hl.config con claves con punto.
    hyprctl eval "hl.config({ [\"general.layout\"] = \"$layout\", [\"general.resize_on_border\"] = $resize, [\"general.extend_border_grab_area\"] = $grab })" \
        >/dev/null 2>&1

    for addr in "${FLOAT_ADDRS[@]}"; do
        hyprctl dispatch "hl.dsp.window.float({ action = \"disable\", window = \"address:$addr\" })" \
            >/dev/null 2>&1
    done
    [ "${#FLOAT_ADDRS[@]}" -gt 0 ] && log "devueltas a tiling ${#FLOAT_ADDRS[@]} ventanas"

    rm -f "$STATE"
    rm -rf "$LOCK"
    log "saliendo"
}
trap cleanup TERM INT EXIT

# Si el state file sobrevivio a un manager matado con SIGKILL, se reutiliza:
# guarda el estado ORIGINAL (dwindle/false), no el ya modificado.
if [ ! -s "$STATE" ]; then
    LAYOUT="$(get_opt general:layout str)"
    RESIZE="$(get_opt general:resize_on_border bool)"
    GRAB="$(get_opt general:extend_border_grab_area int)"
    [ -z "$LAYOUT" ] && LAYOUT="dwindle"
    [ -z "$RESIZE" ] && RESIZE="false"
    [ -z "$GRAB" ] && GRAB="15"

    CLIENTS="$(hyprctl clients -j 2>/dev/null || echo '[]')"
    {
        echo "layout=$LAYOUT"
        echo "resize=$RESIZE"
        echo "grab=$GRAB"
        # Solo ventanas mapeadas, no flotantes, no fullscreen y en workspace
        # normal: las minimizadas (special:minimized) no se tocan.
        printf '%s' "$CLIENTS" | jq -r '
            .[] | select(.mapped == true and .floating == false and .fullscreen == 0)
                | select(.workspace.type == "normal")
                | "float=\(.address)"' 2>/dev/null
    } > "$STATE"
    log "estado guardado: layout=$LAYOUT resize=$RESIZE grab=$GRAB"
else
    log "reutilizando state guardado (manager anterior murio sin limpiar)"
fi

log "activando floating + resize_on_border"
hyprctl eval 'hl.config({ ["general.layout"] = "floating", ["general.resize_on_border"] = true, ["general.extend_border_grab_area"] = 15 })' \
    >/dev/null 2>&1

# Las ventanas abiertas antes del switch no cambian solas con el keyword.
# Las flotamos explicitamente por direccion (sin mover el cursor ni el foco).
count=0
while IFS='=' read -r key value; do
    [ "$key" = "float" ] || continue
    [ -z "$value" ] && continue
    hyprctl dispatch "hl.dsp.window.float({ action = \"enable\", window = \"address:$value\" })" \
        >/dev/null 2>&1
    count=$((count + 1))
done < "$STATE"
[ "$count" -gt 0 ] && log "flotadas $count ventanas ya abiertas"

# El video y los paneles viven solo mientras este vivo el Quickshell de
# nueva-era: cuando muere, restauramos todo.
while running; do
    sleep 1
done
log "quickshell de nueva-era no esta corriendo"
cleanup
