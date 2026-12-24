#!/usr/bin/env bash

COVER_BASE="/tmp/blacknode-music-cover"
MAX_TITLE=32
MAX_ARTIST=28

truncate_text() {
    local text="${1//$'\n'/ }" max="$2"
    (( ${#text} > max )) && text="${text:0:max-1}…"
    printf '%s' "$text"
}

download_cover() {
    local url="$1" out="$2"
    [[ -z "$url" ]] && return 1

    case "$url" in
        file://*)
            local src="${url#file://}"
            src=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))' "$src" 2>/dev/null) || return 1
            [[ -f "$src" ]] || return 1
            cp -- "$src" "$out" || return 1
            ;;
        data:image/*\;base64,*)
            local payload="${url#*base64,}"
            printf '%s' "$payload" | base64 -d > "$out" 2>/dev/null || return 1
            ;;
        http://*|https://*)
            curl -fsSL --max-time 10 -A 'Mozilla/5.0' "$url" -o "$out" 2>/dev/null || return 1
            ;;
        *)
            return 1
            ;;
    esac

    [[ -s "$out" ]] || return 1
    file -b --mime-type "$out" | grep -q '^image/' || return 1
}

notify_track() {
    local status title artist art_url
    IFS=$'\x1f' read -r status title artist art_url < <(
        playerctl metadata --format $'{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{mpris:artUrl}}' 2>/dev/null
    )

    [[ -z "$title" ]] && return
    # With playerctld the active player can change without the title changing.
    local track_key
    track_key=$(printf '%s|%s|%s' "$title" "$artist" "$art_url" | md5sum | cut -c1-10)
    [[ "$track_key" == "$LAST_TRACK" ]] && return
    LAST_TRACK="$track_key"

    title=$(truncate_text "$title" "$MAX_TITLE")
    artist=$(truncate_text "$artist" "$MAX_ARTIST")

    local tmp cover="" ext
    tmp=$(mktemp "${COVER_BASE}.XXXXXX")
    if download_cover "$art_url" "$tmp"; then
        ext=$(file -b --mime-type "$tmp" | sed -e 's|image/||' -e 's|jpeg|jpg|')
        # One file per track/art: a shared path made every notification show the
        # latest cover once the file was overwritten.
        cover="${COVER_BASE}-${track_key}.${ext}"
        mv -f "$tmp" "$cover"
        # Keep the cache bounded; old notifications may still point at files.
        ls -t "${COVER_BASE}"-* 2>/dev/null | tail -n +41 | xargs -r rm -f
    else
        rm -f "$tmp"
    fi

    if [[ -n "$cover" ]]; then
        notify-send -h string:x-canonical-private-synchronous:music -i "$cover" -t 2500 "$title" "$artist"
    else
        notify-send -h string:x-canonical-private-synchronous:music -t 2500 "$title" "$artist"
    fi
}

# Debug helper: dump one notification and exit.
if [[ "${1:-}" == "--once" ]]; then
    notify_track
    exit 0
fi

LAST_TRACK=""
# Keep running across track changes and players that start later.
while true; do
    playerctl --follow metadata --format '{{title}}' 2>/dev/null | while read -r _; do
        notify_track
    done
    sleep 2
done
