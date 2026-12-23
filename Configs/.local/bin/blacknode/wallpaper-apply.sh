#!/usr/bin/env bash
set -euo pipefail

SELECTED="${1:-}"
MODE="${2:-$(cat "${XDG_DATA_HOME:-$HOME/.local/share}/blacknode/theme_mode" 2>/dev/null || echo light)}"
ICON="/tmp/blacknode-icons/appearance/wallpaper.svg"

if [[ -z "$SELECTED" || ! -f "$SELECTED" ]]; then
    notify-send "Wallpaper" "No wallpaper found" -i "$ICON"
    exit 1
fi

pgrep -x awww-daemon >/dev/null || { awww-daemon &>/dev/null & sleep 0.3; }

if ! awww img "$SELECTED" --transition-type=random; then
    notify-send "Wallpaper" "Failed to set wallpaper" -i "$ICON"
    exit 1
fi

cp "$SELECTED" "$HOME/.config/hypr/hyprlock.png"

if ! bash "$HOME/.local/bin/blacknode/apply-colors.sh" "$MODE" "$SELECTED"; then
    notify-send "Wallpaper" "Theme generation failed, wallpaper still applied" -i "$ICON"
    exit 1
fi

killall dunst 2>/dev/null || true
dunst &>/dev/null &
pkill -USR1 cava 2>/dev/null || true
killall -USR1 kitty 2>/dev/null || true

notify-send "Wallpaper" "Correctly applied $SELECTED" -i "$ICON"
