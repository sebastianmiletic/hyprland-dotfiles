#!/usr/bin/env bash
# Configure the rclone "gdrive" remote using YOUR OWN Google OAuth
# "Desktop app" client (needed because rclone's shared OAuth client is currently
# rate-limited by Google with error 403: rate_limit_exceeded).
#
# Usage:
#   rclone-gdrive-ownclient.sh [path/to/client_secret_*.json]
# With no argument it uses the newest JSON file in ~/Downloads containing an
# "installed" OAuth client.
set -u
OUT=/tmp/rclone-authorize.out
LOG=/tmp/rclone-setup.log
CONF_DIR="$HOME/.config/rclone"
CONF="$CONF_DIR/rclone.conf"
mkdir -p "$CONF_DIR"
chmod 700 "$CONF_DIR"

json="${1:-}"
if [ -z "$json" ]; then
  json=$(python3 - <<'PY'
import json, os, time
from pathlib import Path
cands = []
for p in Path.home().joinpath("Downloads").glob("*.json"):
    try:
        data = json.loads(p.read_text())
        if isinstance(data, dict) and "installed" in data and data["installed"].get("client_id"):
            cands.append((p.stat().st_mtime, str(p)))
    except Exception:
        pass
if cands:
    print(sorted(cands, reverse=True)[0][1])
PY
)
fi
if [ -z "$json" ] || [ ! -f "$json" ]; then
  echo "no OAuth client JSON found in ~/Downloads" > "$LOG"
  notify-send -a "Google Drive" -i folder-remote "Google Drive setup" "Download the Desktop OAuth client JSON into ~/Downloads first"
  exit 1
fi

cid=$(python3 - "$json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
print(d["installed"]["client_id"])
PY
)
csec=$(python3 - "$json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
print(d["installed"]["client_secret"])
PY
)
if [ -z "$cid" ] || [ -z "$csec" ]; then
  echo "invalid OAuth client JSON: $json" > "$LOG"
  exit 1
fi

: > "$OUT"
echo "waiting for auth url (own OAuth client)" > "$LOG"
rclone authorize "drive" "$cid" "$csec" --auth-no-open-browser >"$OUT" 2>&1 &
pid=$!
url=""
for _ in $(seq 1 150); do
  url=$(grep -Eo 'https?://[^"[:space:]]+' "$OUT" 2>/dev/null | grep -m1 -E '/auth\?|accounts\.google\.com' || true)
  [ -n "$url" ] && break
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.1
done
if [ -z "$url" ]; then
  echo "no auth url" > "$LOG"
  sed 's/{.*}/{redacted}/' "$OUT" | tail -10 >> "$LOG"
  exit 1
fi
echo "auth url opened in browser (own client)" > "$LOG"
if [ -x /usr/lib64/firefox/firefox ]; then
  setsid /usr/lib64/firefox/firefox "$url" >/dev/null 2>&1 < /dev/null &
else
  setsid xdg-open "$url" >/dev/null 2>&1 < /dev/null &
fi

for _ in $(seq 1 3600); do
  grep -q 'End paste' "$OUT" 2>/dev/null && break
  kill -0 "$pid" 2>/dev/null || break
  sleep 1
done

token=$(python3 - <<'PY'
import re, json
try:
    s=open('/tmp/rclone-authorize.out').read()
    m=re.search(r'--->\s*(\{.*?\})\s*<---End paste', s, re.S)
    if m:
        print(json.dumps(json.loads(m.group(1)), separators=(',', ':')))
except Exception:
    pass
PY
)
if [ -n "$token" ]; then
  umask 077
  {
    echo '[gdrive]'
    echo 'type = drive'
    echo "client_id = $cid"
    echo "client_secret = $csec"
    echo 'scope = drive'
    echo "token = $token"
  } > "$CONF"
  chmod 600 "$CONF"
  rm -f "$OUT"
  echo "configured gdrive remote (own client)" > "$LOG"
  rclone lsd gdrive: --max-depth 1 > /tmp/rclone-gdrive-list.txt 2>&1 || true
  echo "listing done" >> "$LOG"
  notify-send -a "Google Drive" -i folder-remote "Google Drive connected" "rclone remote gdrive is ready"
else
  echo "auth failed or cancelled" > "$LOG"
  sed 's/{.*}/{redacted}/' "$OUT" 2>/dev/null | tail -8 >> "$LOG"
  rm -f "$OUT"
  notify-send -a "Google Drive" -i folder-remote "Google Drive sign-in failed" "Run rclone-gdrive-ownclient.sh to try again"
fi
