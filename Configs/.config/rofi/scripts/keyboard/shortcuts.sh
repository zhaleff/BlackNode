#!/usr/bin/env bash
ROFI_DIR="$HOME/.config/rofi"
THEME="$ROFI_DIR/themes/presets/submenu.rasi"

declare -A actions=(
    ["󰌍  Back"]="$ROFI_DIR/scripts/launcher.sh"
    ["SUPER + B  →  Firefox"]="firefox"
    ["SUPER + D  →  Kitty"]="kitty"
    ["SUPER + E  →  Dolphin"]="dolphin"
    ["SUPER + Y  →  Spotify"]="spotify"
    ["SUPER + SPACE  →  BlackNode menu"]="bash ~/.config/rofi/scripts/launcher.sh"
    ["SUPER + R  →  App launcher"]="rofi -show drun"
    ["SUPER + M  →  Music player"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call music toggle"
    ["SUPER + X  →  Power menu (rofi)"]="~/.config/rofi/scripts/system/powermenu.sh"
    ["SUPER + SHIFT + X  →  Power menu (wlogout)"]="wlogout -b 6"
    ["SUPER + SHIFT + S  →  Screenshots"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call screenshot region"
    ["SUPER + SHIFT + A  →  Pavucontrol"]="pavucontrol"
    ["SUPER + CTRL + A  →  Google Lens"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call screenshot lens"
    ["SUPER + G  →  Screen recorder"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call recorder toggle"
    ["SUPER + W  →  Wallpaper select"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call wallpaper toggle"
    ["SUPER + V  →  Clipboard"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call clipboard toggle"
    ["SUPER + SHIFT + T  →  Tasks"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call tasks toggle"
    ["SUPER + SHIFT + W  →  What's New"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call whatsnew toggle"
    ["SUPER + SHIFT + Y  →  Syncthing"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call syncthing toggle"
    ["SUPER + O  →  Bluetooth"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call bluetooth toggle"
    ["SUPER + I  →  WiFi"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call wifi toggle"
    ["SUPER + U  →  Storage"]="qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call usb toggle"
    ["SUPER + ESCAPE  →  Lock screen"]="hyprlock"
)

choice=$(printf '%s\n' "${!actions[@]}" | sort | rofi -dmenu -theme "$THEME" -p "Keybinds")
[[ -z "$choice" ]] && exit 0

cmd="${actions[$choice]}"
eval "$cmd" & disown
