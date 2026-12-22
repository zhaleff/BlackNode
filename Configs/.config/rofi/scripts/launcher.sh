#!/usr/bin/env bash
ROFI_DIR="$HOME/.config/rofi"
THEME="$ROFI_DIR/themes/presets/submenu.rasi"

choice=$(printf '%s\n' \
    "󰤨  WiFi" \
    "󰂯  Bluetooth" \
    "󰕾  Audio" \
    "󰂚  Notification" \
    "󰗡  Tasks" \
    "󰑓  Reload" \
    "  Keyboard Layout" \
    "󰎈  Music" \
    "  Clipboard" \
    "󰌌  Shorcuts" \
    "󰍹  Monitor" \
    "  Pomodoro" \
    "󰆞  Screenshots" \
    "  Record Screen" \
    "󰸉  Wallpaper" \
    "󰞅  Emoji Picker" \
    "󰎕  Whats New" \
    "󰐥  Session" \
    | rofi -dmenu -theme "$THEME" -p "BlackNode")

[[ -z "$choice" ]] && exit 0

case "$choice" in
    *"WiFi")        exec bash "$ROFI_DIR/scripts/network/wifi.sh" ;;
    *"Bluetooth")   exec bash "$ROFI_DIR/scripts/bluetooth/bluetooth.sh" ;;
    *"Audio")       exec bash "$ROFI_DIR/scripts/audio/audio.sh" ;;
    *"Notification")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call notifications toggle ;;
    *"Tasks")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call tasks toggle ;;
    *"Reload")      exec bash "$ROFI_DIR/scripts/system/reload.sh" ;;
    *"Keyboard Layout") exec bash "$ROFI_DIR/scripts/keyboard/kb-layout.sh" ;;
    *"Music")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call music toggle ;;
    *"Clipboard")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call clipboard toggle ;;
    *"Shorcuts")    exec bash "$ROFI_DIR/scripts/keyboard/shortcuts.sh" ;;
    *"Monitor")     exec bash "$ROFI_DIR/scripts/display/monitor.sh" ;;
    *"Pomodoro")    exec bash "$ROFI_DIR/scripts/pomodoro/pomodoro.sh" ;;
    *"Record Screen") exec bash "$ROFI_DIR/scripts/recording/recordscreen.sh" ;;
    *"Screenshots") exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call screenshot region ;;
    *"Wallpaper")   exec bash "$ROFI_DIR/scripts/appearance/wallpaper.sh" ;;
    *"Emoji Picker") exec bash "$ROFI_DIR/scripts/utilities/emoji.sh" ;;
    *"Whats New")   exec bash "$ROFI_DIR/scripts/system/whatnews.sh" ;;
    *"Session")     exec bash "$ROFI_DIR/scripts/system/powermenu.sh" ;;
esac
