#!/usr/bin/env bash
ROFI_DIR="$HOME/.config/rofi"
THEME="$ROFI_DIR/themes/presets/submenu.rasi"

choice=$(printf '%s\n' \
    "󰤨  WiFi" \
    "󰂯  Bluetooth" \
    "󰕾  Audio" \
    "󰂚  Notification" \
    "󰗡  Tasks" \
    "󰃭  Calendar" \
    "󰑓  Reload" \
    "  Keyboard Layout" \
    "󰎈  Music" \
    "  Clipboard" \
    "󰌌  Shorcuts" \
    "󰍹  Monitor" \
    "󱂬  Workspaces" \
    "  Pomodoro" \
    "󰆞  Screenshots" \
    "󰄄  Google Lens" \
    "  Quick Record" \
    "󰸉  Wallpaper" \
    "󰞅  Emoji Picker" \
    "󰎕  Whats New" \
    "󰓦  Syncthing" \
    "󰋊  Storage" \
    "󰐥  Session" \
    | rofi -dmenu -theme "$THEME" -p "BlackNode" -theme-str 'listview { columns: 2; }' -theme-str 'window { width: 47%; }'  )

[[ -z "$choice" ]] && exit 0

case "$choice" in
    *"WiFi")        exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call wifi toggle ;;
    *"Bluetooth")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call bluetooth toggle ;;
    *"Audio")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call sound toggle ;;
    *"Notification") exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call notifications toggle ;;
    *"Tasks")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call tasks toggle ;;
    *"Calendar")    exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call calendar toggle ;;
    *"Reload")      exec bash "$ROFI_DIR/scripts/system/reload.sh" ;;
    *"Keyboard Layout") exec bash "$ROFI_DIR/scripts/keyboard/kb-layout.sh" ;;
    *"Music")       exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call music toggle ;;
    *"Clipboard")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call clipboard toggle ;;
    *"Shorcuts")    exec bash "$ROFI_DIR/scripts/keyboard/shortcuts.sh" ;;
    *"Monitor")     exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call displays toggle ;;
    *"Workspaces")  exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call workspaces toggle ;;
    *"Pomodoro")    exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call pomodoro toggle ;;
    *"Quick Record") exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call recorder toggle ;;
    *"Screenshots") exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call screenshot region ;;
    *"Google Lens") exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call screenshot lens ;;
    *"Wallpaper")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call wallpaper toggle ;;
    *"Emoji Picker") exec bash "$ROFI_DIR/scripts/utilities/emoji.sh" ;;
    *"Whats New")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call whatsnew toggle ;;
    *"Syncthing")   exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call syncthing toggle ;;
    *"Storage")     exec qs -p ~/BlackNode/Configs/.config/quickshell/bn ipc call usb toggle ;;
    *"Session")     exec bash "$ROFI_DIR/scripts/system/powermenu.sh" ;;
esac
