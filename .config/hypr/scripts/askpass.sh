#!/usr/bin/env bash
# Zenity-based sudo askpass helper for Hyprland setup scripts.
exec /usr/bin/zenity --password --title="Hyprland setup" \
  --text="${ASKPASS_TEXT:-Enter your login password to apply the system change}"
