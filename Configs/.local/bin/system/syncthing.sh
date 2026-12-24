#!/usr/bin/env bash
# Syncthing helper: one place that talks to the REST API for Waybar and the
# Quickshell panel. Syncthing stays the source of truth; nothing is cached.
#
#   syncthing.sh waybar                       Waybar JSON (text/class/tooltip)
#   syncthing.sh snapshot                     Full JSON snapshot for the panel
#   syncthing.sh pause-all|resume-all
#   syncthing.sh pause-folder <id>|resume-folder <id>
#   syncthing.sh pause-device <id>|resume-device <id>
#   syncthing.sh sync-all
#   syncthing.sh sync-folder <id>
#   syncthing.sh sync-device <id>
#
# API key: $SYNCTHING_API_KEY or <apikey> from config.xml.
# Address: $SYNCTHING_URL or <gui><address> from config.xml, else 127.0.0.1:8384.

set -u

ICON="󰓦"

config_path() {
    local candidate
    for candidate in \
        "${SYNCTHING_CONFIG:-}" \
        "${XDG_STATE_HOME:-$HOME/.local/state}/syncthing/config.xml" \
        "$HOME/.local/state/syncthing/config.xml" \
        "${XDG_CONFIG_HOME:-$HOME/.config}/syncthing/config.xml" \
        "$HOME/.config/syncthing/config.xml"; do
        [ -n "$candidate" ] && [ -r "$candidate" ] && { printf '%s\n' "$candidate"; return 0; }
    done
    return 1
}

CONFIG="$(config_path || true)"

API_KEY="${SYNCTHING_API_KEY:-}"
if [ -z "$API_KEY" ] && [ -n "$CONFIG" ]; then
    API_KEY="$(sed -n 's:.*<apikey>\([^<]*\)</apikey>.*:\1:p' "$CONFIG" | head -1)"
fi

BASE="${SYNCTHING_URL:-}"
if [ -z "$BASE" ] && [ -n "$CONFIG" ]; then
    gui_block="$(awk '/<gui[ >]/{found=1} found{print} /<\/gui>/{found=0}' "$CONFIG")"
    address="$(sed -n 's:.*<address>\([^<]*\)</address>.*:\1:p' <<<"$gui_block" | head -1)"
    [[ "$address" == 0.0.0.0:* ]] && address="127.0.0.1:${address#*:}"
    [ -n "$address" ] && BASE="http://$address"
fi
BASE="${BASE:-http://127.0.0.1:8384}"
BASE="${BASE%/}"

api() {
    curl -fsS -m 4 -H "X-API-Key: $API_KEY" "$@" 2>/dev/null
}

post() {
    curl -fsS -m 4 -X POST -H "X-API-Key: $API_KEY" "$@" >/dev/null 2>&1
}

encode() {
    jq -rn --arg v "$1" '$v|@uri'
}

# Syncthing 2.x pauses folders through their config object, not /rest/db/pause.
patch_folder() {
    local id="$1" paused="$2"
    curl -fsS -m 4 -X PATCH -H "X-API-Key: $API_KEY" \
        -H "Content-Type: application/json" -d "{\"paused\": $paused}" \
        "$BASE/rest/config/folders/$(encode "$id")" >/dev/null 2>&1
}

set_all_folders() {
    local paused="$1" payload
    payload="$(api "$BASE/rest/config/folders" | jq -c --argjson p "$paused" 'map(.paused = $p)')" || return 1
    [ -n "$payload" ] || return 1
    printf '%s' "$payload" | curl -fsS -m 4 -X PUT -H "X-API-Key: $API_KEY" \
        -H "Content-Type: application/json" -d @- "$BASE/rest/config/folders" >/dev/null 2>&1
}

fail_snapshot() {
    jq -nc --arg url "$BASE" --arg error "$1" \
        '{ok: false, url: $url, error: $error}'
    exit 0
}

build_snapshot() {
    [ -n "$API_KEY" ] || fail_snapshot "No Syncthing API key found"

    local status folders_cfg devices_cfg connections stats version
    status="$(api "$BASE/rest/system/status")" || fail_snapshot "Syncthing is not reachable"
    folders_cfg="$(api "$BASE/rest/config/folders")" || fail_snapshot "Could not read folders"
    devices_cfg="$(api "$BASE/rest/config/devices")" || fail_snapshot "Could not read devices"
    connections="$(api "$BASE/rest/system/connections")" || connections='{"connections":{}}'
    stats="$(api "$BASE/rest/stats/folder")" || stats='{}'
    version="$(api "$BASE/rest/system/version" | jq -r '.version // empty')"

    local folders="[]" id label paused path db comp state need errors
    local local_files global_files need_bytes global_bytes completion
    local shared last_file last_at last_time
    while IFS=$'\t' read -r id label paused path; do
        [ -n "$id" ] || continue
        db="$(api "$BASE/rest/db/status?folder=$(encode "$id")")" || db=''
        comp="$(api "$BASE/rest/db/completion?folder=$(encode "$id")")" || comp=''
        if [ -n "$db" ]; then
            state="$(jq -r '.state // "unknown"' <<<"$db")"
            need="$(jq -r '.needFiles // 0' <<<"$db")"
            errors="$(jq -r '(.errors // 0) + (.pullErrors // 0)' <<<"$db")"
            local_files="$(jq -r '.localFiles // 0' <<<"$db")"
            global_files="$(jq -r '.globalFiles // 0' <<<"$db")"
        else
            state="unknown" need=0 errors=0 local_files=0 global_files=0
        fi
        need_bytes="$(jq -r '.needBytes // 0' <<<"$comp")"
        global_bytes="$(jq -r '.globalBytes // 0' <<<"$comp")"
        completion="$(jq -r '.completion // 100' <<<"$comp")"
        shared="$(jq -r --arg id "$id" '.[] | select(.id == $id) | [.devices[]?.deviceID] | join(",")' <<<"$folders_cfg")"
        last_file="$(jq -r --arg id "$id" '.[$id].lastFile.filename // ""' <<<"$stats")"
        last_at="$(jq -r --arg id "$id" '.[$id].lastFile.at // ""' <<<"$stats")"
        last_time=""
        [ -n "$last_at" ] && last_time="$(date -d "$last_at" +%H:%M 2>/dev/null)"
        if [ "$paused" = "true" ]; then state="paused"
        elif [ "$errors" -gt 0 ] 2>/dev/null; then state="error"
        elif [ "$state" = "syncing" ] || [ "$need" -gt 0 ] 2>/dev/null; then state="syncing"
        elif [ "$state" = "unknown" ]; then state="idle"
        fi
        folders="$(jq -c --arg id "$id" --arg label "$label" --arg path "$path" \
            --arg state "$state" --argjson paused "$paused" \
            --argjson need "${need:-0}" --argjson errors "${errors:-0}" \
            --argjson localFiles "${local_files:-0}" --argjson globalFiles "${global_files:-0}" \
            --argjson needBytes "${need_bytes:-0}" --argjson globalBytes "${global_bytes:-0}" \
            --argjson completion "${completion:-100}" --arg shared "$shared" \
            --arg lastFile "$last_file" --arg lastFileTime "$last_time" \
            '. + [{id: $id, label: $label, path: $path, paused: $paused,
                   state: $state, needFiles: $need, errors: $errors,
                   localFiles: $localFiles, globalFiles: $globalFiles,
                   needBytes: $needBytes, globalBytes: $globalBytes,
                   completion: $completion,
                   sharedDevices: ($shared | split(",") | map(select(length > 0))),
                   lastFile: $lastFile, lastFileTime: $lastFileTime}]' <<<"$folders")"
    done < <(jq -r '.[] | [.id, (.label // .id), (.paused|tostring), (.path // "")] | @tsv' <<<"$folders_cfg")

    local myid devices="[]" did dname dpaused dconn dcomp
    myid="$(jq -r '.myID // ""' <<<"$status")"
    while IFS=$'\t' read -r did dname dpaused; do
        [ -n "$did" ] || continue
        dconn="$(jq -c --arg id "$did" '.connections[$id] // {}' <<<"$connections")"
        dcomp="$(api "$BASE/rest/db/completion?device=$(encode "$did")")" || dcomp='{}'
        [ -n "$dcomp" ] || dcomp='{}'
        devices="$(jq -c --arg id "$did" --arg name "$dname" --argjson paused "$dpaused" \
            --argjson conn "$dconn" --argjson comp "$dcomp" --argjson folders "$folders" \
            '. + [{id: $id, name: $name,
                   paused: $paused,
                   connected: ($conn.connected // false),
                   address: ($conn.address // ""),
                   clientVersion: ($conn.clientVersion // ""),
                   inBytesTotal: ($conn.inBytesTotal // 0),
                   outBytesTotal: ($conn.outBytesTotal // 0),
                   completion: ($comp.completion // null),
                   needBytes: ($comp.needBytes // 0),
                   sharedFolders: ($folders | map(select(.sharedDevices | index($id))) | length)}]' \
            <<<"$devices")"
    done < <(jq -r --arg myid "$myid" \
        '.[] | select(.deviceID != $myid) | [.deviceID, (.name // (.deviceID[0:7])), (.paused|tostring)] | @tsv' \
        <<<"$devices_cfg")

    jq -nc --arg url "$BASE" --arg version "$version" \
        --argjson status "$status" --argjson folders "$folders" --argjson devices "$devices" '
        ($folders | length) as $fc
        | ($devices | length) as $dc
        | {
            ok: true,
            url: $url,
            version: $version,
            uptime: ($status.uptime // 0),
            myID: ($status.myID // ""),
            paused: ($fc > 0 and ([$folders[].paused] | all)),
            folders: $folders,
            devices: $devices
        }'
}

# Move pending files in a folder to the top of the transfer queue. Best effort:
# Syncthing pushes outgoing changes on its own after a scan.
prio_folder() {
    local id="$1" name count=0
    [ -n "$id" ] || return 0
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        post "$BASE/rest/db/prio?folder=$(encode "$id")&file=$(encode "$name")" || true
        count=$((count + 1))
        [ "$count" -ge 40 ] && break
    done < <(api "$BASE/rest/db/need?folder=$(encode "$id")" \
        | jq -r '[.progress[]?, .queued[]? | .name] | .[]' 2>/dev/null)
}

# Trigger an immediate scan and wait until lastScan changes so the UI can
# confirm it really ran. Returns 0 when confirmed, 2 when only requested
# (timeout), 1 on failure.
rescan_folder() {
    local id="$1" before after deadline code
    before="$(api "$BASE/rest/stats/folder" | jq -r --arg id "$id" '.[$id].lastScan // ""')"
    post "$BASE/rest/db/scan?folder=$(encode "$id")" || return 1
    deadline=$((SECONDS + 6))
    code=2
    while [ "$SECONDS" -lt "$deadline" ]; do
        sleep 0.4
        after="$(api "$BASE/rest/stats/folder" | jq -r --arg id "$id" '.[$id].lastScan // ""')"
        if [ -n "$after" ] && [ "$after" != "$before" ]; then code=0; break; fi
    done
    prio_folder "$id"
    return "$code"
}

sync_all() {
    local before after deadline code=2 id
    before="$(api "$BASE/rest/stats/folder")" || return 1
    post "$BASE/rest/db/scan" || return 1
    deadline=$((SECONDS + 6))
    while [ "$SECONDS" -lt "$deadline" ]; do
        sleep 0.4
        after="$(api "$BASE/rest/stats/folder")" || continue
        if [ -n "$after" ] && jq -e --argjson before "$before" \
            'to_entries | any(.value.lastScan != ($before[.key].lastScan // ""))' \
            <<<"$after" >/dev/null; then
            code=0
            break
        fi
    done
    while IFS= read -r id; do
        prio_folder "$id"
    done < <(jq -r '.[].id' <<<"$before")
    return "$code"
}

# Scan every folder shared with a device and prioritize pending transfers.
# Exit 3 means the scan ran but the peer is currently offline.
sync_device() {
    local id="$1" folders_cfg connected rc=0 folder code
    folders_cfg="$(api "$BASE/rest/config/folders")" || return 1
    while IFS= read -r folder; do
        [ -n "$folder" ] || continue
        rescan_folder "$folder"
        code=$?
        [ "$code" = 1 ] && rc=1
        [ "$code" = 2 ] && [ "$rc" = 0 ] && rc=2
    done < <(jq -r --arg id "$id" \
        '.[] | select(any(.devices[]?; .deviceID == $id)) | .id' <<<"$folders_cfg")

    connected="$(api "$BASE/rest/system/connections" \
        | jq -r --arg id "$id" '.connections[$id].connected // false')"
    [ "$rc" = 0 ] && [ "$connected" != "true" ] && rc=3
    return "$rc"
}

state_class() {
    jq -r '
        if (.ok // false) | not then "disconnected"
        elif (.paused // false) then "paused"
        elif ([.folders[]?.state] | index("error")) != null then "error"
        elif ([.folders[]?.state] | index("syncing")) != null then "syncing"
        else "idle" end'
}

waybar_output() {
    local snapshot class tooltip folders syncing paused connected total version label
    snapshot="$(build_snapshot)"
    class="$(state_class <<<"$snapshot")"
    version="$(jq -r '.version // ""' <<<"$snapshot")"
    folders="$(jq -r '.folders | length' <<<"$snapshot")"
    syncing="$(jq -r '[.folders[]? | select(.state == "syncing" or .state == "error")] | length' <<<"$snapshot")"
    paused="$(jq -r '[.folders[]? | select(.state == "paused")] | length' <<<"$snapshot")"
    connected="$(jq -r '[.devices[]? | select(.connected and (.paused | not))] | length' <<<"$snapshot")"
    total="$(jq -r '.devices | length' <<<"$snapshot")"

    if [ "$class" = "disconnected" ]; then
        tooltip="Syncthing: not reachable"$'\n'"Click to open the panel"
    else
        case "$class" in
        paused) label="Paused" ;;
        error) label="Sync error" ;;
        syncing) label="Syncing" ;;
        *) label="Idle" ;;
        esac
        tooltip="Syncthing${version:+ $version} · $label"$'\n'
        tooltip+="$folders folder$([ "$folders" = "1" ] || echo s) · $syncing active · $paused paused"$'\n'
        tooltip+="$connected/$total device$([ "$total" = "1" ] || echo s) connected"
    fi

    jq -nc --arg text "$ICON" --arg class "$class" --arg tooltip "$tooltip" \
        '{text: $text, class: $class, tooltip: $tooltip}'
}

case "${1:-snapshot}" in
waybar) waybar_output ;;
snapshot) build_snapshot ;;
pause-all) post "$BASE/rest/system/pause"; set_all_folders true ;;
resume-all) post "$BASE/rest/system/resume"; set_all_folders false ;;
pause-folder) patch_folder "${2:?}" true ;;
resume-folder) patch_folder "${2:?}" false ;;
pause-device) post "$BASE/rest/system/pause?device=$(encode "${2:?}")" ;;
resume-device) post "$BASE/rest/system/resume?device=$(encode "${2:?}")" ;;
sync-all) sync_all; exit $? ;;
sync-folder) rescan_folder "${2:?}"; exit $? ;;
sync-device) sync_device "${2:?}"; exit $? ;;
*)
    printf 'usage: %s waybar|snapshot|pause-all|resume-all|pause-folder <id>|resume-folder <id>|pause-device <id>|resume-device <id>|sync-all|sync-folder <id>|sync-device <id>\n' \
        "$0" >&2
    exit 2
    ;;
esac
