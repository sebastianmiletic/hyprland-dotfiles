#!/usr/bin/env bash
# Command+W: close the active browser tab (any browser). Never opens the
# wallpaper manager. If the pocket-dots picker happens to be open, close it.
set -u
PICKER="$HOME/.config/quickshell/pocket-wallpaper"

# If the picker overlay is open, let Command+W dismiss it instead of acting
# on the window hidden behind it.
if [ "$(qs -c pocket-wallpaper ipc call pocketWallpaper state 2>/dev/null || true)" = "open" ]; then
  qs -c pocket-wallpaper ipc call pocketWallpaper close >/dev/null 2>&1 || true
  exit 0
fi

active="$(hyprctl activewindow -j 2>/dev/null || true)"
address="$(printf '%s' "$active" | jq -r '.address // empty' 2>/dev/null)"
class="$(printf '%s' "$active" | jq -r '[.class, .initialClass] | map(select(. != null and . != "")) | join(" ")' 2>/dev/null | tr '[:upper:]' '[:lower:]')"

# Fallback when a layer briefly makes activewindow report nothing: use the
# most recently focused real window.
if [ -z "$class" ]; then
  class="$(hyprctl clients -j 2>/dev/null | jq -r 'sort_by(.focusHistoryID) | map(select(.hidden == false and .mapped == true)) | first | [(.class // ""), (.initialClass // "")] | join(" ")' 2>/dev/null | tr '[:upper:]' '[:lower:]')"
fi

CMD_W_LOG="${CMD_W_LOG:-/tmp/cmd-w.log}"
printf '%s class=[%s] address=[%s]\n' "$(date +%T)" "$class" "$address" >> "$CMD_W_LOG"

case "$class" in
  *firefox*|*brave*|*chrome*|*chromium*|*zen*|*librewolf*|*edge*|*opera*|*vivaldi*|*waterfox*|*floorp*|*tor-browser*|*mullvad*|*falkon*|*epiphany*|*webkit*|*palemoon*|*basilisk*|*seamonkey*|*ungoogled*|*browser*)
    if [ -n "$address" ]; then
      # Hyprland 0.56 Lua dispatcher: send Ctrl+W directly to this browser
      # window. (The old hyprctl "sendshortcut ..." syntax is gone in Lua.)
      res="$(hyprctl dispatch "hl.dsp.send_shortcut({ mods = \"CTRL\", key = \"W\", window = \"address:$address\" })" 2>&1 || true)"
      printf '%s send_shortcut=[%s]\n' "$(date +%T)" "$res" >> "$CMD_W_LOG"
      if [ "$(printf '%s' "$res" | tr -d '[:space:]')" != "ok" ]; then
        wtype -M ctrl -k w -m ctrl >/dev/null 2>&1 || true
      fi
    fi
    ;;
  *finder*)
    if [ -n "$address" ]; then
      hyprctl dispatch "hl.dsp.window.close({ window = \"address:$address\" })" >/dev/null 2>&1 || true
    fi
    ;;
  *)
    # Outside browsers/Finder Command+W does nothing; Option+W toggles the picker.
    ;;
esac
