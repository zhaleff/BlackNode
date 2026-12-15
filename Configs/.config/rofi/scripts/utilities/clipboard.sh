#!/usr/bin/env bash
ROFI_DIR="$HOME/.config/rofi"
THEME="$ROFI_DIR/themes/presets/submenu.rasi"
PINS_DIR="$HOME/.local/share/cliphist/pins"
TMP_DIR="${XDG_RUNTIME_DIR:-/tmp}/blacknode-clipboard"
MAX_ENTRIES=30
MAX_THUMBS=10
ICON_THEME="$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")"
ICON_THEME="${ICON_THEME:-Adwaita}"
mkdir -p "$PINS_DIR"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

for bin in cliphist wl-copy; do
    command -v "$bin" >/dev/null 2>&1 || { notify-send "Clipboard" "Missing: $bin"; exit 1; }
done

MENU_FILE="$TMP_DIR/menu"

text_preview() {
    head -c 80 <<< "$1" | tr '\n\t' '  '
}

image_meta() {
    local descriptor="$1" format="" dimensions=""
    if [[ "$descriptor" =~ ([0-9]+x[0-9]+) ]]; then
        dimensions="${BASH_REMATCH[1]//x/×}"
    fi
    if [[ "$descriptor" =~ ([A-Za-z0-9]+)[[:space:]]+[0-9]+x[0-9]+ ]]; then
        format="${BASH_REMATCH[1]^^}"
    fi
    if [[ -n "$format" && -n "$dimensions" ]]; then
        printf '%s · %s' "$format" "$dimensions"
    else
        printf 'Image'
    fi
}

append_entry() {
    local label="$1" icon="$2"
    if [[ -n "$icon" ]]; then
        printf '%s\0icon\x1f%s\n' "$label" "$icon" >> "$MENU_FILE"
    else
        printf '%s\n' "$label" >> "$MENU_FILE"
    fi
}

pick_entry() {
    local prompt="$1" empty_msg="$2" source="$3"
    local -a keys=()
    local id content label thumb
    local thumb_count=0

    : > "$MENU_FILE"
    append_entry "Back" "go-previous"

    if [[ "$source" == "cliphist" ]]; then
        while IFS=$'\t' read -r id content; do
            [[ -z "$id" ]] && continue
            [[ ${#keys[@]} -ge $MAX_ENTRIES ]] && break
            keys+=("$id")

            if [[ "$content" == "[[ binary data"* ]]; then
                label="$(image_meta "$content")"
                thumb=""
                if [[ $thumb_count -lt $MAX_THUMBS ]]; then
                    thumb="$TMP_DIR/clip-$id.png"
                    if cliphist decode "$id" > "$thumb" 2>/dev/null && [[ -s "$thumb" ]]; then
                        ((thumb_count++))
                    else
                        thumb=""
                    fi
                fi
                append_entry "$label" "${thumb:-image-x-generic}"
            else
                append_entry "$(text_preview "$content")" "text-x-generic"
            fi
        done < <(cliphist list 2>/dev/null)

        [[ ${#keys[@]} -eq 0 ]] && { notify-send "Clipboard" "$empty_msg"; return 1; }
    else
        for f in "$PINS_DIR"/*; do
            [[ -e "$f" ]] || continue
            keys+=("$f")

            if file "$f" | grep -qi image; then
                label="$(identify -format '%m · %wx%h' "$f" 2>/dev/null | sed 's/x/×/')"
                label="${label:-Image}"
                thumb=""
                if [[ $thumb_count -lt $MAX_THUMBS ]]; then
                    thumb="$f"
                    ((thumb_count++))
                fi
                append_entry "$label" "${thumb:-image-x-generic}"
            else
                append_entry "$(text_preview "$(head -c 80 "$f")")" "text-x-generic"
            fi
        done
        [[ ${#keys[@]} -eq 0 ]] && { notify-send "Clipboard" "$empty_msg"; return 1; }
    fi

    local selected_line
    selected_line=$(rofi -dmenu -theme "$THEME" -p "$prompt" -l 10 -format i -show-icons -icon-theme "$ICON_THEME" \
        -theme-str 'element-icon { size: 64px; } element { padding: 10px 16px; }' < "$MENU_FILE")
    [[ -z "$selected_line" || "$selected_line" -eq 0 ]] && return 1

    echo "${keys[$((selected_line - 1))]}"
}

show_history() {
    local id
    id=$(pick_entry "Clipboard" "Clipboard is empty" "cliphist") || { main_menu; return; }
    cliphist decode "$id" 2>/dev/null | wl-copy
    notify-send "Clipboard" "Copied"
    main_menu
}

pin_entry() {
    local id
    id=$(pick_entry "Pin Item" "Nothing to pin" "cliphist") || { main_menu; return; }
    cliphist decode "$id" > "$PINS_DIR/pin_$(date +%s%N)" 2>/dev/null
    notify-send "Clipboard" "Pinned"
    main_menu
}

show_pinned() {
    local file
    file=$(pick_entry "Pinned" "No pinned items" "pins") || { main_menu; return; }
    wl-copy < "$file"
    notify-send "Clipboard" "Copied pinned item"
    main_menu
}

delete_history() {
    cliphist wipe 2>/dev/null
    wl-copy -c 2>/dev/null
    notify-send "Clipboard" "History wiped"
}

main_menu() {
    local choice
    choice=$(printf '%s\n' \
        "󰌍  Back" \
        "  History" \
        "󰐃  Pinned" \
        "󰐃  Pin Item" \
        "󰚃  Wipe" \
        | rofi -dmenu -theme "$THEME" -p "Clipboard")

    case "$choice" in
        *"Back")     exec bash "$ROFI_DIR/scripts/launcher.sh" ;;
        *"History")  show_history ;;
        *"Pinned")   show_pinned ;;
        *"Pin Item") pin_entry ;;
        *"Wipe")     delete_history ;;
    esac
}

main_menu
