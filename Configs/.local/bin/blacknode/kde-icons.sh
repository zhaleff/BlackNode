#!/usr/bin/env bash
set -euo pipefail

# Run automatically by matugen after the KDE color scheme is written.
# Picks the KDE icon variant that matches the current mode and applies the
# freshly generated color scheme, so no manual step is ever needed.

MODE_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/blacknode/theme_mode"
mode=$(cat "$MODE_FILE" 2>/dev/null || echo light)
case "$mode" in
    dark) theme="breeze-plus-dark" ;;
    *)    theme="breeze-plus" ;;
esac

if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "$theme"
fi

# Refresh KDE icon cache so running apps pick the new theme/colors.
rm -f "$HOME/.cache/icon-cache.kcache" 2>/dev/null || true

# Apply the generated scheme (light/dark) if the KDE tool is available.
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
    plasma-apply-colorscheme BlackNodeM3 >/dev/null 2>&1 || true
fi
