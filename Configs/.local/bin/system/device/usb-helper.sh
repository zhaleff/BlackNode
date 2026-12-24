#!/usr/bin/env bash
# USB storage helper: one place that reads lsblk and talks to udisks2 for the
# Quickshell panel. The kernel and udisks2 stay the source of truth.
#
#   usb-helper.sh snapshot
#   usb-helper.sh mount <device>
#   usb-helper.sh unmount <device>
#   usb-helper.sh eject <disk>

set -u

json() {
    jq -nc "$@"
}

error() {
    json --arg error "$1" '{ok: false, error: $error}'
    exit 0
}

command -v lsblk >/dev/null 2>&1 || error "lsblk not found"

snapshot() {
    local raw devices
    raw="$(lsblk -J -b -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT,TRAN,RM,HOTPLUG,RO,MODEL,VENDOR,UUID 2>/dev/null)" \
        || error "Could not read block devices"

    devices="$(jq -c '
        [ .blockdevices[]
          | select(.type == "disk")
          | select(.rm == true or .tran == "usb" or .hotplug == true)
          | {
              name, path: ("/dev/" + .name), size,
              model: ((.model // "") | gsub("^ +| +$"; "")),
              vendor: ((.vendor // "") | gsub("^ +| +$"; "")),
              removable: (.rm == true),
              partitions: ((.children // [])
                | map(select(.type == "part" or .fstype != null)
                    | { name, path: ("/dev/" + .name), size,
                        fstype: (.fstype // ""), label: (.label // ""),
                        mountpoint: (.mountpoint // ""), uuid: (.uuid // ""),
                        ro: (.ro // false),
                        mounted: ((.mountpoint // "") != "") })
              )
            }
        ]
    ' <<<"$raw")" || error "Could not parse block devices"

    # Usage for mounted partitions, measured from the mount point.
    local path mountpoint used total options
    while IFS=$'\t' read -r path mountpoint; do
        [ -n "$mountpoint" ] || continue
        read -r used total < <(df -B1 --output=used,size "$mountpoint" 2>/dev/null | tail -1)
        options="$(findmnt -no OPTIONS --target "$mountpoint" 2>/dev/null | head -1)"
        devices="$(jq -c --arg path "$path" --argjson used "${used:-0}" \
            --argjson total "${total:-0}" --arg options "$options" '
            (.[].partitions[] | select(.path == $path)) |= (. + {used: $used, total: $total, options: $options})
        ' <<<"$devices")"
    done < <(jq -r '.[].partitions[] | [.path, .mountpoint] | @tsv' <<<"$devices")

    jq -nc --argjson devices "$devices" '{ok: true, devices: $devices}'
}

action() {
    local out
    out="$("$@" 2>&1)" || error "${out:-Command failed}"
    json --arg message "$out" '{ok: true, message: $message}'
}

case "${1:-snapshot}" in
snapshot)
    snapshot
    ;;
mount)
    if [ "${3:-}" = "ro" ]; then
        action udisksctl mount -b "${2:?}" -o ro
    else
        action udisksctl mount -b "${2:?}"
    fi
    ;;
unmount)
    action udisksctl unmount -b "${2:?}"
    ;;
eject)
    disk="${2:?}"
    while IFS= read -r part; do
        [ -n "$part" ] && udisksctl unmount -b "$part" >/dev/null 2>&1
    done < <(lsblk -ln -o NAME,MOUNTPOINT "$disk" 2>/dev/null | awk '$2 != "" {print "/dev/" $1}')
    action udisksctl power-off -b "$disk"
    ;;
*)
    printf 'usage: %s snapshot|mount <device> [ro]|unmount <device>|eject <disk>\n' "$0" >&2
    exit 2
    ;;
esac
