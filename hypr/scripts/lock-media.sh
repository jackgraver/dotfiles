#!/usr/bin/env bash
# Now-playing lines for the lock screen; nothing at all when nothing plays.
# Usage: lock-media.sh title|artist|art      art prints the path of the cover image

# One call: hyprlock asks every few seconds for as long as the screen is locked
IFS=$'\x1f' read -r status title artist art < <(playerctl metadata --format \
    $'{{status}}\x1f{{trunc(title, 40)}}\x1f{{trunc(artist, 44)}}\x1f{{mpris:artUrl}}' 2>/dev/null)
if [ -z "$status" ] || [ "$status" = "Stopped" ]; then status=""; title=""; artist=""; art=""; fi

# Covers that live on the web are kept, a few at a time
cover() {
    local dir="${XDG_CACHE_HOME:-$HOME/.cache}/lock-covers" file
    case "$art" in
        file://*)
            file=$(printf '%b' "${art#file://}" | sed 's/%\([0-9A-Fa-f][0-9A-Fa-f]\)/\\x\1/g')
            file=$(printf '%b' "$file") ;;
        https://*)
            file="$dir/$(printf '%s' "$art" | sha1sum | cut -d' ' -f1)"
            if [ ! -s "$file" ]; then
                mkdir -p "$dir"
                find "$dir" -type f -mtime +7 -delete
                curl -sfL --max-time 5 --max-filesize 5000000 -o "$file.new" -- "$art" && mv "$file.new" "$file"
            fi ;;
    esac
    [ -s "$file" ] && echo "$file" || echo "$HOME/.config/hypr/assets/blank.png"
}

case "$1" in
    title)  echo "$title" ;;
    artist) echo "$artist${artist:+$([ "$status" = Paused ] && echo '  ·  paused')}" ;;
    art)    cover ;;
esac
