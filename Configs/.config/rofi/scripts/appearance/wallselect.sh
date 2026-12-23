#!/usr/bin/env bash

PROFILES_BASE="$HOME/.local/share/blacknode"
ACTIVE_FILE="$PROFILES_BASE/active_profile"
MODE_FILE="$PROFILES_BASE/theme_mode"
WALL_DIR="$HOME/Pictures/Wallpapers/"
WALLPAPER_NAME=$(basename "$SELECTED")
ICON="/tmp/blacknode-icons/appearance/wallpaper.svg"

if [[ -f "$ACTIVE_FILE" ]]; then
    active=$(cat "$ACTIVE_FILE")
    profile_walls="$PROFILES_BASE/profiles/$active/walls"
    [[ -d "$profile_walls" ]] && WALL_DIR="$profile_walls"
fi

SELECTED=$(find "$WALL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.gif" \) \
    | while read -r img; do
        printf '%s\0icon\x1f%s\n' "$img" "$img"
      done \
    | rofi -dmenu -i -show-icons -theme "$HOME/.config/rofi/themes/presets/wallselect.rasi")

[[ -z "$SELECTED" ]] && exit 0

exec bash "$HOME/.local/bin/blacknode/wallpaper-apply.sh" "$SELECTED"
