#!/usr/bin/env bash

QS_PATH="$(cd "$(dirname "$0")/../.." && pwd)"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/mic-watch.lock"
flock -n 9 || exit 0

prev=""

apps() {
    pactl -f json list source-outputs | jq -r '
        .[]
        | select(.corked == false and .properties["media.name"] != "Peak detect")
        | .properties["application.name"] // "Unknown app"' | sort -u
}

check() {
    local now
    now=$(apps)
    [[ $now == "$prev" ]] && return

    if [[ -n $now ]]; then
        qs -p "$QS_PATH" ipc call privacy microphone on
    else
        qs -p "$QS_PATH" ipc call privacy microphone off
    fi
    prev=$now
}

check

while read -r _; do
    check
done < <(pactl subscribe | grep --line-buffered "source-output")
