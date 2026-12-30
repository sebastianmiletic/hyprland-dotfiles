#!/usr/bin/env bash
# Called by the pocket-dots WallpaperPicker. Applies the selected image through
# the illogical-impulse switchwall (monochrome palette + WallpaperFx transition).
export ILLOGICAL_IMPULSE_VIRTUAL_ENV="$HOME/.local/state/quickshell/.venv"
export PATH="$HOME/.local/bin:$PATH"
export WALLPAPER_SKIP_UPSCALE_PROMPT=1
exec bash "$HOME/.config/quickshell/ii/scripts/colors/switchwall.sh" "$1"
