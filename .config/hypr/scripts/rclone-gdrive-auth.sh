#!/usr/bin/env bash
# Interactive one-time Google Drive OAuth for rclone, opened in the desktop
# browser. On success writes ~/.config/rclone/rclone.conf and tests the remote.
set -u
OUT=/tmp/rclone-authorize.out
LOG=/tmp/rclone-setup.log
mkdir -p "$HOME/.config/rclone"
chmod 700 "$HOME/.config/rclone"
: > "$OUT"
echo "waiting for auth url" > "$LOG"
rclone authorize "drive" --auth-no-open-browser >"$OUT" 2>&1 &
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
  rm -f "$OUT"
  exit 1
fi
echo "auth url opened in browser" > "$LOG"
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
  printf '[gdrive]\ntype = drive\nscope = drive\ntoken = %s\n' "$token" > "$HOME/.config/rclone/rclone.conf"
  chmod 600 "$HOME/.config/rclone/rclone.conf"
  rm -f "$OUT"
  echo "configured gdrive remote" > "$LOG"
  rclone lsd gdrive: --max-depth 1 > /tmp/rclone-gdrive-list.txt 2>&1 || true
  echo "listing done" >> "$LOG"
else
  echo "auth failed or cancelled" > "$LOG"
  sed 's/{.*}/{redacted}/' "$OUT" 2>/dev/null | tail -8 >> "$LOG"
  rm -f "$OUT"
fi
