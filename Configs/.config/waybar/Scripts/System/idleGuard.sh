#!/usr/bin/env bash
# Waybar frontend for Quickshell's IdleGuard. Quickshell is the only source
# of truth for idle state and the Wayland inhibitor; this script renders its
# JSON status and forwards clicks over IPC. SIGRTMIN+9 refreshes it on demand.

set -u

QS_PATH="$HOME/BlackNode/Configs/.config/quickshell/bn"

ipc() {
    qs -p "$QS_PATH" ipc call idleguard "$@" 2>/dev/null
}

status() {
    local raw
    raw="$(ipc status)"
    if [[ -z "$raw" ]] || ! jq -e . >/dev/null 2>&1 <<<"$raw"; then
        printf '{"text":"󰛊","class":"unavailable","tooltip":"IdleGuard unavailable"}\n'
        return
    fi
    jq -cn --argjson d "$raw" '
        def tip: . + "\nLeft click: Idle toolbar\nRight click: Toggle stay awake";
        if $d.inhibiting then
            ($d.remaining) as $r |
            (if $r < 0 then
                {text: "󰅶", sub: "Stay awake · Always on"}
             else
                (((($r + 59) / 60) | floor)) as $m |
                {text: "󰅶 \($m)m", sub: "Stay awake · \($m) min left"}
             end) as $s |
            {text: $s.text, class: "activated", tooltip: ($s.sub | tip)}
        else
            {text: "󰛊", class: "deactivated", tooltip: ("Idle active · Normal timers" | tip)}
        end
    '
}

case "${1:-}" in
    menu)   ipc toggleMenu >/dev/null ;;
    toggle) ipc toggleInhibit >/dev/null ;;
    *)      status ;;
esac
