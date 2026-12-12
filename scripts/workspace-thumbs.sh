#!/usr/bin/env bash
# Miniaturas en vivo de los workspaces normales para WorkspaceList.qml.
# Hyprland no expone una captura por workspace, asi que se recorre cada uno,
# se graba el monitor y se vuelve al workspace original. El QML oculta la lista
# mientras corre para que su propia capa no aparezca en las miniaturas.
set -u

dir="${1:-/tmp/opencode/nueva-era-ws-thumbs}"
mkdir -p "$dir"
rm -f "$dir"/ws-*.jpg "$dir"/ids.txt

current="$(hyprctl -j activeworkspace 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin).get("id", 1))' 2>/dev/null || echo 1)"
monitor="$(hyprctl -j monitors 2>/dev/null | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d[0].get("name","DP-1") if d else "DP-1")' 2>/dev/null || echo DP-1)"

python3 - "$dir" <<'PY'
import json, subprocess, sys

out_dir = sys.argv[1]
def j(cmd):
    return json.loads(subprocess.check_output(cmd).decode())

workspaces = j(["hyprctl", "-j", "workspaces"])
clients = j(["hyprctl", "-j", "clients"])

result = []
ids = []
for ws in workspaces:
    if ws.get("type") != "normal":
        continue
    wins = []
    for c in clients:
        cws = c.get("workspace") or {}
        if cws.get("name") != ws.get("name"):
            continue
        title = str(c.get("title") or "")
        cls = str(c.get("initialClass") or c.get("class") or "")
        if not title and not cls:
            continue
        wins.append({"title": title[:60], "class": cls, "address": c.get("address", "")})
    wid = ws.get("id")
    result.append({
        "id": wid,
        "name": str(ws.get("name", wid)),
        "thumb": "ws-%s.jpg" % wid,
        "windows": wins,
    })
    ids.append(str(wid))

with open(out_dir + "/state.json", "w") as f:
    json.dump({"workspaces": result}, f)
with open(out_dir + "/ids.txt", "w") as f:
    f.write("\n".join(ids) + ("\n" if ids else ""))
PY

if [ -f "$dir/ids.txt" ]; then
    while IFS= read -r wid; do
        [ -z "$wid" ] && continue
        hyprctl dispatch "hl.dsp.focus({ workspace = \"$wid\" })" >/dev/null 2>&1 || true
        sleep 0.18
        grim -o "$monitor" -t jpeg -q 55 "$dir/ws-$wid.jpg" >/dev/null 2>&1 || true
    done < "$dir/ids.txt"
fi

hyprctl dispatch "hl.dsp.focus({ workspace = \"$current\" })" >/dev/null 2>&1 || true
