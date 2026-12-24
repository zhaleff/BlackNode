#!/usr/bin/env bash
# WiFi helper: one place that talks to NetworkManager for the Waybar script
# and the Quickshell panel. NetworkManager stays the source of truth.
#
#   wifi-helper.sh snapshot
#   wifi-helper.sh scan
#   wifi-helper.sh toggle
#   wifi-helper.sh connect <ssid>     (password on stdin, optional)
#   wifi-helper.sh disconnect
#   wifi-helper.sh forget <connection>

set -u

json() {
    jq -nc "$@"
}

error() {
    json --arg error "$1" '{ok: false, error: $error}'
    exit 0
}

command -v nmcli >/dev/null 2>&1 || error "nmcli not found"
systemctl is-active --quiet NetworkManager || error "NetworkManager is not running"

wifi_device() {
    nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="wifi"{print $1; exit}'
}

wifi_enabled() {
    [ "$(nmcli radio wifi 2>/dev/null)" = "enabled" ]
}

snapshot() {
    local device enabled active ip gateway dns mac saved networks raw
    device="$(wifi_device)"
    enabled=false
    wifi_enabled && enabled=true
    active=""
    ip=""
    gateway=""
    dns=""
    mac=""

    if [ -n "$device" ]; then
        active="$(nmcli -t -f GENERAL.CONNECTION device show "$device" 2>/dev/null \
            | sed -n 's/^GENERAL.CONNECTION://p' | head -1)"
        [ "$active" = "--" ] && active=""
        ip="$(nmcli -t -f IP4.ADDRESS device show "$device" 2>/dev/null \
            | head -1 | cut -d: -f2)"
        gateway="$(nmcli -t -f IP4.GATEWAY device show "$device" 2>/dev/null \
            | cut -d: -f2- | head -1)"
        dns="$(nmcli -t -f IP4.DNS device show "$device" 2>/dev/null \
            | cut -d: -f2- | awk 'NF' | paste -sd ',')"
        mac="$(nmcli -t -f GENERAL.HWADDR device show "$device" 2>/dev/null \
            | cut -d: -f2- | head -1)"
    fi

    saved="$(nmcli -t -f NAME,TYPE connection show 2>/dev/null \
        | awk -F: '$2=="802-11-wireless"{print $1}' | jq -R . | jq -s .)"

    raw="$(mktemp)"
    if [ "$enabled" = true ]; then
        nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,FREQ device wifi list 2>/dev/null \
            | while IFS= read -r line; do
                # nmcli escapes ':' inside fields as '\:'
                line="${line//\\:/$'\x1f'}"
                IFS=: read -r in_use ssid signal security freq <<<"$line"
                ssid="${ssid//$'\x1f'/:}"
                [ -z "$ssid" ] && continue
                printf '%s\t%s\t%s\t%s\t%s\n' \
                    "$ssid" "$signal" "${security:-}" "$([ "$in_use" = "*" ] && echo 1 || echo 0)" "${freq:-}"
            done \
            | sort -t$'\t' -k2,2nr \
            | awk -F'\t' '!seen[$1]++' >"$raw"
    fi

    networks="$(jq -R -s --arg active "$active" --argjson saved "$saved" '
        split("\n")
        | map(select(length > 0) | split("\t")
            | {ssid: .[0], signal: (.[1] | tonumber), security: .[2], active: .[3] == "1",
               freq: ((.[4] // "") | sub(" MHz"; "") | tonumber? // 0)})
        | map(. as $n | $n + {
            band: (if $n.freq >= 5925 then "6 GHz" elif $n.freq >= 4900 then "5 GHz" else "2.4 GHz" end),
            secure: ($n.security != "" and $n.security != "--"),
            saved: (($saved | index($n.ssid)) != null),
            active: ($n.active or $n.ssid == $active)
        })
        | sort_by(-.signal)
    ' "$raw")"
    rm -f "$raw"

    json --arg device "$device" --argjson enabled "$enabled" \
        --arg active "$active" --arg ip "$ip" \
        --arg gateway "$gateway" --arg dns "$dns" --arg mac "$mac" \
        --argjson saved "$saved" --argjson networks "$networks" '
        {ok: true, device: $device, enabled: $enabled, activeSsid: $active,
         ip: $ip, gateway: $gateway, dns: $dns, mac: $mac,
         saved: $saved, networks: $networks}'
}

details() {
    local name="$1"
    nmcli connection show "$name" >/dev/null 2>&1 || error "Connection not found: $name"

    local autoconnect metered priority band mac uuid ipv4 gateway dns
    autoconnect="$(nmcli -g connection.autoconnect connection show "$name" 2>/dev/null)"
    metered="$(nmcli -g connection.metered connection show "$name" 2>/dev/null)"
    priority="$(nmcli -g connection.autoconnect-priority connection show "$name" 2>/dev/null)"
    band="$(nmcli -g 802-11-wireless.band connection show "$name" 2>/dev/null)"
    mac="$(nmcli -g 802-11-wireless.cloned-mac-address connection show "$name" 2>/dev/null)"
    uuid="$(nmcli -g connection.uuid connection show "$name" 2>/dev/null)"
    ipv4="$(nmcli -g ipv4.method connection show "$name" 2>/dev/null)"
    gateway="$(nmcli -g ipv4.gateway connection show "$name" 2>/dev/null)"
    dns="$(nmcli -g ipv4.dns connection show "$name" 2>/dev/null | paste -sd ',')"

    json --arg name "$name" --arg autoconnect "$autoconnect" --arg metered "$metered" \
        --arg priority "${priority:-0}" --arg band "$band" --arg mac "$mac" \
        --arg uuid "$uuid" --arg ipv4 "$ipv4" --arg gateway "$gateway" --arg dns "$dns" '
        {ok: true, name: $name, autoconnect: ($autoconnect == "yes"),
         metered: $metered, priority: ($priority | tonumber? // 0),
         band: $band, mac: $mac, uuid: $uuid,
         ipv4: $ipv4, gateway: $gateway, dns: $dns}'
}

set_option() {
    local name="$1" key="$2" value="${3:-}" field out device
    case "$key" in
    autoconnect)
        [[ "$value" == "yes" || "$value" == "no" ]] || error "Invalid autoconnect value"
        field="connection.autoconnect" ;;
    metered)
        [[ "$value" =~ ^(yes|no|unknown)$ ]] || error "Invalid metered value"
        field="connection.metered" ;;
    priority)
        [[ "$value" =~ ^-?[0-9]+$ ]] || error "Invalid priority value"
        field="connection.autoconnect-priority" ;;
    band)
        [[ "$value" =~ ^(bg|a)?$ ]] || error "Invalid band value"
        field="802-11-wireless.band" ;;
    mac)
        [[ "$value" =~ ^(stable|random|permanent)?$ ]] || error "Invalid MAC policy"
        field="802-11-wireless.cloned-mac-address" ;;
    *)
        error "Unknown option: $key" ;;
    esac

    out="$(nmcli connection modify "$name" "$field" "$value" 2>&1)" \
        || error "${out:-Could not apply the option}"
    device="$(wifi_device)"
    [ -n "$device" ] && nmcli device reapply "$device" >/dev/null 2>&1
    json '{ok: true}'
}

case "${1:-snapshot}" in
snapshot)
    snapshot
    ;;
scan)
    nmcli device wifi rescan >/dev/null 2>&1 || true
    json '{ok: true}'
    ;;
toggle)
    if wifi_enabled; then nmcli radio wifi off >/dev/null 2>&1
    else nmcli radio wifi on >/dev/null 2>&1; fi
    json '{ok: true}'
    ;;
connect)
    ssid="${2:?}"
    password=""
    IFS= read -r password || password=""
    if [ -n "$password" ]; then
        out="$(nmcli device wifi connect "$ssid" password "$password" 2>&1)"
    else
        out="$(nmcli device wifi connect "$ssid" 2>&1)"
    fi
    if [ $? -ne 0 ]; then
        error "${out:-Could not connect}"
    fi
    json '{ok: true}'
    ;;
disconnect)
    device="$(wifi_device)"
    [ -n "$device" ] || error "No WiFi device"
    nmcli device disconnect "$device" >/dev/null 2>&1
    json '{ok: true}'
    ;;
details)
    details "${2:?}"
    ;;
set-option)
    set_option "${2:?}" "${3:?}" "${4:-}"
    ;;
forget)
    name="${2:?}"
    nmcli connection delete "$name" >/dev/null 2>&1 || error "Could not forget $name"
    json '{ok: true}'
    ;;
*)
    printf 'usage: %s snapshot|scan|toggle|connect <ssid>|disconnect|forget <connection>|details <connection>|set-option <connection> <key> <value>\n' "$0" >&2
    exit 2
    ;;
esac
