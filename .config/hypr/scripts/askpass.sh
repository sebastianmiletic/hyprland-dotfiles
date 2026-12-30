#!/usr/bin/env bash
# Minimal dark-glass askpass prompt for sudo -A / SUDO_ASKPASS callers.
# Matches the Quickshell polkit card: custom lock icon, quiet typography, one field.
prompt="${ASKPASS_TEXT:-Enter your password to continue}"
case "$prompt" in
    *[Pp]assword*:*) prompt="${prompt%:}" ;;
esac
# Escape the few characters pango markup treats specially.
prompt="${prompt//&/&amp;}"
prompt="${prompt//</&lt;}"
prompt="${prompt//>/&gt;}"

exec rofi -no-config -dmenu -password -no-fixed-num-lines \
    -theme "$HOME/.config/rofi/askpass.rasi" \
    -window-title "Authentication" \
    -p "Password" \
    -mesg "$prompt" <<< ""
