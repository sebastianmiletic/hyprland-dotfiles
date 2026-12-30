#!/usr/bin/env bash
# Frees the ~300-400 MB pocket-dots wallpaper picker process shortly after the
# picker has been closed (selection / Escape / Command+W). If it is reopened
# before the grace period ends, the kill is cancelled.
closed=0
for _ in $(seq 1 60); do
  state="$(qs -c pocket-wallpaper ipc call pocketWallpaper state 2>/dev/null || true)"
  [ -n "$state" ] && break
  sleep 0.1
done

for _ in $(seq 1 240); do
  if ! pgrep -f '^qs -c pocket-wallpaper$' >/dev/null 2>&1; then
    exit 0
  fi
  state="$(qs -c pocket-wallpaper ipc call pocketWallpaper state 2>/dev/null || true)"
  if [ "$state" = "closed" ]; then
    closed=$((closed + 1))
  else
    closed=0
  fi
  if [ "$closed" -ge 3 ]; then
    pkill -f '^qs -c pocket-wallpaper$' 2>/dev/null || true
    exit 0
  fi
  sleep 0.5
done
