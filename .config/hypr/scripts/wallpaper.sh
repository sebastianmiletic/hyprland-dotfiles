#!/usr/bin/env bash
# Adapter so the Ricelin pill's wallpaper strip drives our existing
# pocket-dots/II wallpaper system (switchwall.sh + WallpaperFx) instead of
# Ricelin's awww/mpvpaper setup. Keeps pill features intact while preserving
# the desktop's own wallpaper picker, transitions and theming.
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}"
dir_file="$state_dir/ricelin-wallpaper-dir"
state_file="$state_dir/ricelin-wallpaper"
config_file="$HOME/.config/illogical-impulse/config.json"
wp_dir="$HOME/Pictures/wallpapers"

case "${1:-}" in
    resolve)
        mkdir -p "$state_dir"
        printf '%s\n' "$wp_dir" > "$dir_file"
        jq -r '.background.wallpaperPath // empty' "$config_file" 2>/dev/null > "$state_file" || true
        ;;
    set)
        path="${2:-}"
        [ -f "$path" ] || exit 1
        "$HOME/.config/quickshell/pocket-wallpaper/apply-wallpaper.sh" "$path"
        printf '%s\n' "$path" > "$state_file"
        ;;
    *)
        echo "usage: wallpaper.sh resolve | set <image>" >&2
        exit 2
        ;;
esac
