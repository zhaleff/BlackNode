#!/usr/bin/env bash

QS_PATH="$(cd "$(dirname "$0")/../.." && pwd)"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/camera-watch.lock"
flock -n 9 || exit 0

prev=""

apps() {
    for pid in $(fuser /dev/video* 2>/dev/null); do
        ps -p "$pid" -o comm=
    done | grep -vE '^(wireplumber|pipewire)$' | sort -u
}

check() {
    local now
    now=$(apps)
    [[ $now == "$prev" ]] && return

    if [[ -n $now ]]; then
        qs -p "$QS_PATH" ipc call privacy camera on
    else
        qs -p "$QS_PATH" ipc call privacy camera off
    fi
    prev=$now
}

while true; do
    check
    sleep 1
done
