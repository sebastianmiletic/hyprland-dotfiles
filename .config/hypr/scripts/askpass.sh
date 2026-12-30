#!/usr/bin/env bash
exec /usr/bin/zenity --password --title="Hyprland setup" \
  --text="${ASKPASS_TEXT:-Enter your login password to apply the system change}"
