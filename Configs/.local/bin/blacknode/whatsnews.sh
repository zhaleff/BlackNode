#!/usr/bin/env bash

ICON="/tmp/blacknode-icons/system/whatsnew.svg"
REMOTE_URL="https://raw.githubusercontent.com/zhaleff/BlackNode/main/whatnews.json"
SEEN_FILE="$HOME/.local/share/blacknode/whatsnew_seen"

mkdir -p "$(dirname "$SEEN_FILE")"
touch "$SEEN_FILE"

entries=$(curl -fsS --max-time 8 "$REMOTE_URL" 2>/dev/null) || exit 0
[[ -z "$entries" ]] && exit 0

cutoff=$(date -d "10 days ago" +%F)
unseen=$(jq -r --arg cutoff "$cutoff" --rawfile seen "$SEEN_FILE" '
    ($seen | split("\n")) as $seen_ids
    | [.entries[]?
       | select((.date // "") == "" or (.date // "") >= $cutoff)
       | select(.id != null and .id != "")
       | select(.id as $id | ($seen_ids | index($id)) | not)
       | .id]
    | unique
    | .[]
' <<<"$entries" 2>/dev/null) || exit 0
[[ -z "$unseen" ]] && exit 0

count=$(printf '%s\n' "$unseen" | grep -c .)
if (( count == 1 )); then
    title="New BlackNode update"
else
    title="$count new BlackNode updates"
fi

notify-send -i "$ICON" "$title" "Open What's New: SUPER + SHIFT + W"
printf '%s\n' "$unseen" >> "$SEEN_FILE"
