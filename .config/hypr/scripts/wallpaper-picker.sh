#!/usr/bin/env bash
# Option+W: toggle the pocket-dots coverflow wallpaper manager.
set -u
PICKER="$HOME/.config/quickshell/pocket-wallpaper"

# Toggle if the picker is already running and answering IPC.
if qs -c pocket-wallpaper ipc call pocketWallpaper toggle >/dev/null 2>&1; then
  exit 0
fi

# Not running: start it, wait for IPC, then explicitly open it.
if ! pgrep -f '^qs -c pocket-wallpaper$' >/dev/null 2>&1; then
  nohup qs -c pocket-wallpaper > /tmp/pocket-wallpaper-picker.log 2>&1 &
fi
for _ in $(seq 1 60); do
  sleep 0.1
  if qs -c pocket-wallpaper ipc call pocketWallpaper state >/dev/null 2>&1; then
    break
  fi
done
sleep 0.15
for _ in 1 2 3 4 5; do
  qs -c pocket-wallpaper ipc call pocketWallpaper openPicker >/dev/null 2>&1
  sleep 0.35
  [ "$(qs -c pocket-wallpaper ipc call pocketWallpaper state 2>/dev/null || true)" = "open" ] && break
done
nohup bash "$PICKER/watchdog.sh" >/dev/null 2>&1 &
