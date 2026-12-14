#!/usr/bin/env bash
set -euo pipefail

# Single entry point for regenerating the whole Material You palette.
# Used by the wallpaper picker and by the Dark/Light switches, so colors and
# icons are always regenerated automatically (never run anything by hand).

STATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/blacknode"
MODE_FILE="$STATE_DIR/theme_mode"
mkdir -p "$STATE_DIR"

mode="${1:-$(cat "$MODE_FILE" 2>/dev/null || echo light)}"
wall="${2:-}"

if [[ -z "$wall" ]]; then
    wall=$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1)
fi

if [[ -z "$wall" || ! -f "$wall" ]]; then
    echo "apply-colors: no wallpaper found" >&2
    exit 1
fi

printf '%s' "$mode" > "$MODE_FILE"

matugen image "$wall" -m "$mode" --source-color-index 0
