#!/usr/bin/env bash
# Live wallpaper vinculado a "nueva-era": muestra el video en DP-1 solo
# mientras corre Quickshell con este perfil. Al volver a la config default,
# mpvpaper se detiene y reaparece el jpg estatico de hyprpaper.
# Lo lanza TopHub.qml (Component.onCompleted) con Quickshell.execDetached.
#
# Subcomandos (usados por WallpaperBridge / WallpaperTransition):
#   freeze <archivo>  captura el frame actual del video por IPC de mpv
#   switch <id>       cambia el video en caliente con loadfile (sun/moon/void)
#   start             modo por defecto: el manager de siempre

set -u

VIDEO="/home/aaronfailer/Descargas/monochrome-midnight-horizon-stars-moewalls-com.mp4"
SUN_VIDEO="/home/aaronfailer/Descargas/green-tree-moewalls-com.mp4"
MOON_VIDEO="/home/aaronfailer/Descargas/peaceful-meadow-moewalls-com.mp4"
MPVPAPER="/home/aaronfailer/.local/bin/mpvpaper"
PROFILE_DIR="/home/aaronfailer/.config/quickshell-nueva-era"
MONITOR="DP-1"
LOGDIR="/tmp/opencode/nueva-era"
LOCK="$LOGDIR/live-wallpaper.lock"
PIDFILE="$LOGDIR/live-wallpaper.mpvpaper.pid"
SOCKET="$LOGDIR/mpvpaper.sock"
CURRENT_FILE="$LOGDIR/current-video"
LOG="$LOGDIR/wallpaper.log"

mkdir -p "$LOGDIR"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }

export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

# ---------------------------------------------------------------------------
# Comandos en caliente. No toman el lock: pueden correr mientras el manager
# sigue vivo.
# ---------------------------------------------------------------------------
video_for() {
    case "${1:-}" in
        sun)  printf '%s\n' "$SUN_VIDEO" ;;
        moon) printf '%s\n' "$MOON_VIDEO" ;;
        *)    printf '%s\n' "$VIDEO" ;;
    esac
}

case "${1:-start}" in
    freeze)
        target="${2:-}"
        [ -n "$target" ] || exit 1
        src="$VIDEO"
        if [ -f "$CURRENT_FILE" ]; then
            candidate="$(cat "$CURRENT_FILE" 2>/dev/null || true)"
            [ -f "$candidate" ] && src="$candidate"
        fi

        # Solo nos interesa el frame mas reciente.
        find "$LOGDIR" -maxdepth 1 -name 'frozen-*.png' \
            ! -name "$(basename "$target")" -delete 2>/dev/null || true

        # mpvpaper expone IPC para time-pos, pero no soporta screenshot-to-file
        # (devuelve un archivo vacio). Se pide la posicion y se extrae el frame
        # con ffmpeg: es mas rapido que intentar el screenshot y esperar.
        pos="0"
        if [ -S "$SOCKET" ]; then
            raw="$(printf '{"command":["get_property","time-pos"]}\n' \
                | socat -T 1 - "UNIX-CONNECT:$SOCKET" 2>/dev/null || true)"
            pos="$(printf '%s' "$raw" | python3 -c 'import sys,re
m=re.search(r"\"data\"\s*:\s*([0-9.]+)", sys.stdin.read())
print(m.group(1) if m else "0")' 2>/dev/null || echo 0)"
        fi
        ffmpeg -nostdin -y -ss "$pos" -i "$src" -frames:v 1 \
            -loglevel error "$target" >>"$LOG" 2>&1 || {
                log "fallo la captura del frame"
                exit 1
            }
        log "frame congelado en t=$pos: $(basename "$target")"
        exit 0
        ;;

    switch)
        id="${2:-}"
        next="$(video_for "$id")"
        if [ ! -f "$next" ]; then
            log "video destino no encontrado: $next"
            exit 1
        fi
        printf '%s\n' "$next" > "$CURRENT_FILE"
        if [ -S "$SOCKET" ]; then
            printf '{"command":["loadfile","%s","replace"]}\n' "$next" \
                | socat -T 1 - "UNIX-CONNECT:$SOCKET" >/dev/null 2>>"$LOG" || true
            log "switch -> $id ($next)"
            exit 0
        fi
        log "socket de mpv no disponible, no pude cambiar a $id"
        exit 1
        ;;

    # Carga el video nuevo y espera a que mpv este realmente reproduciendolo.
    # La capa de transicion muestra el frame viejo mientras tanto, asi el
    # usuario nunca ve el frame negro de la carga: cuando la onda lo consume,
    # el video nuevo ya esta andando detras.
    preload)
        id="${2:-}"
        next="$(video_for "$id")"
        if [ ! -f "$next" ]; then
            log "video destino no encontrado: $next"
            exit 1
        fi
        if [ ! -S "$SOCKET" ]; then
            log "socket de mpv no disponible, no pude precargar $id"
            exit 1
        fi
        printf '%s\n' "$next" > "$CURRENT_FILE"
        printf '{"command":["loadfile","%s","replace"]}\n' "$next" \
            | socat -T 1 - "UNIX-CONNECT:$SOCKET" >/dev/null 2>>"$LOG" || true
        for _ in $(seq 1 40); do
            raw="$(printf '{"command":["get_property","path"]}\n' \
                | socat -T 1 - "UNIX-CONNECT:$SOCKET" 2>/dev/null || true)"
            printf '%s' "$raw" | grep -qF "$next" && break
            sleep 0.1
        done
        # Un par de frames para que el decoder tenga imagen lista.
        sleep 0.15
        log "preload -> $id listo ($next)"
        exit 0
        ;;
esac

# ---------------------------------------------------------------------------
# Manager (start)
# ---------------------------------------------------------------------------
if [ ! -x "$MPVPAPER" ] || [ ! -f "$VIDEO" ]; then
    log "FALTA mpvpaper o el video, salgo"
    exit 1
fi

# Instancia unica. No tocar el socket ni el archivo de estado antes de tomar
# el lock: una recarga de Quickshell dispara otro manager que debe retirarse
# sin romperle el IPC al mpvpaper que ya esta corriendo. Quickshell puede
# recargar el QML mientras editamos y vuelve a disparar Component.onCompleted:
# en ese caso el manager viejo sigue vivo y este nuevo simplemente se retira.
# Nada de matar al anterior (eso generaba una carrera y mpvpaper huerfanos).
if ! mkdir "$LOCK" 2>/dev/null; then
    lockpid=""
    [ -f "$LOCK/pid" ] && lockpid="$(cat "$LOCK/pid" 2>/dev/null || true)"
    if [ -n "$lockpid" ] && kill -0 "$lockpid" 2>/dev/null; then
        log "ya hay un manager activo (pid $lockpid), salgo"
        exit 0
    fi
    log "lock huerfano, lo tomo"
    rm -rf "$LOCK"
    mkdir "$LOCK" 2>/dev/null || exit 0
fi
echo "$$" > "$LOCK/pid"

# Estado inicial recien cuando este manager es el dueno del lock.
printf '%s\n' "$VIDEO" > "$CURRENT_FILE"
rm -f "$SOCKET"

MPVPID=""
cleanup() {
    trap - TERM INT EXIT
    if [ -n "$MPVPID" ] && kill -0 "$MPVPID" 2>/dev/null; then
        log "deteniendo mpvpaper (pid $MPVPID)"
        kill "$MPVPID" 2>/dev/null || true
        wait "$MPVPID" 2>/dev/null || true
    fi
    rm -f "$PIDFILE"
    rm -f "$SOCKET"
    rm -rf "$LOCK"
    log "saliendo"
}
trap cleanup TERM INT EXIT

# Si un manager anterior murio con SIGKILL, su mpvpaper quedo huerfano. Lo
# cerramos por PID (nunca con pkill -x: eso mataria el video de otro manager).
if [ -f "$PIDFILE" ]; then
    oldpid="$(cat "$PIDFILE" 2>/dev/null || true)"
    if [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; then
        log "cerrando mpvpaper huerfano (pid $oldpid)"
        kill "$oldpid" 2>/dev/null || true
        sleep 0.5
    fi
    rm -f "$PIDFILE"
fi

log "arrancando video en $MONITOR"
# stdout trae la barra de progreso de mpv; se descarta, stderr va al log.
# input-ipc-server permite congelar el frame y cambiar el video sin reiniciar.
# Sin --profile=fast: ese perfil fuerza escalado bilinear y desactiva el
# downscaling correcto, que se nota mucho al pasar 4K -> 1080p.
"$MPVPAPER" -o "no-audio --loop-file=inf --osc=no --no-cache \
scale=ewa_lanczossharp scale-antiring=0.6 \
correct-downscaling=yes linear-downscaling=yes dither=yes \
input-ipc-server=$SOCKET" \
    "$MONITOR" "$VIDEO" > /dev/null 2>> "$LOG" &
MPVPID=$!
echo "$MPVPID" > "$PIDFILE"
log "mpvpaper pid=$MPVPID socket=$SOCKET"

# El video vive solo mientras este vivo el Quickshell de nueva-era.
while pgrep -f "quickshell --no-detailed-logs -p $PROFILE_DIR" >/dev/null 2>&1; do
    sleep 1
done
log "quickshell de nueva-era no esta corriendo"
