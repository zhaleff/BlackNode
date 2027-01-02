#!/usr/bin/env bash
set -euo pipefail

layouts_dir="$HOME/.config/waybar/Layouts"
config_file="$HOME/.config/waybar/config.jsonc"
name="blacknode"

if [[ ! -f "$layouts_dir/$name.jsonc" ]]; then
    first=$(find "$layouts_dir" -maxdepth 1 -name '*.jsonc' -print -quit)
    [[ -n "$first" ]] || exit 0
    name=$(basename "$first" .jsonc)
fi

cat > "$config_file" <<CONFIG
{
  "include": [
    "~/.config/waybar/Layouts/${name}.jsonc"
  ],
  "layer": "top",
  "position": "top",
  "height": 30,
  "margin-left": 8,
  "margin-right": 8,
  "margin-top": 5,
  "margin-bottom": 0,
  "spacing": 2,
  "reload_style_on_change": true
}
CONFIG

killall waybar 2>/dev/null || true
waybar >/dev/null 2>&1 &
disown
