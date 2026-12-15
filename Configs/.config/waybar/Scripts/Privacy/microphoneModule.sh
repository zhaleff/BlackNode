#!/usr/bin/env bash

mic_apps=()

while IFS= read -r line; do
    mic_apps+=("$line")
done < <(
    pactl -f json list source-outputs 2>/dev/null |
    jq -r '.[] | select(.corked == false and .properties["media.name"] != "Peak detect") | .properties["application.name"] // "Unknown app"' |
    sort -u
)

mic_count="${#mic_apps[@]}"

if [ "$mic_count" -gt 0 ]; then
    text="󰍬"
    class="mic-active"
    tooltip="Microphone: $(IFS=', '; echo "${mic_apps[*]}")"
else
    text=""
    class="idle"
    tooltip=""
fi

printf '{"text":"%s","class":"%s","tooltip":"%s"}\n' \
    "$text" "$class" "$tooltip"
