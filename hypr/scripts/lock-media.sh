#!/usr/bin/env bash
# Now-playing lines for the lock screen; nothing at all when nothing plays.
# Usage: lock-media.sh title|artist|art      art prints the path of the cover image

# One call: hyprlock asks every few seconds for as long as the screen is locked
IFS=$'\x1f' read -r status title artist art length position < <(playerctl metadata --format \
    $'{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{mpris:artUrl}}\x1f{{mpris:length}}\x1f{{position}}' 2>/dev/null)
if [ -z "$status" ] || [ "$status" = "Stopped" ]; then status=""; title=""; artist=""; art=""; fi

# No artist (Netflix gives only its name): how much is left says more than an empty line
if [ -n "$status" ] && [ -z "$artist" ] && [ "${length:-0}" -gt 0 ]; then
    left=$(( (length - ${position:-0} + 59999999) / 60000000 ))
    [ "$left" -ge 1 ] && artist="$left min left"
fi

trunc() { [ "${#1}" -gt "$2" ] && echo "${1:0:$2}…" || echo "$1"; }

covers="${XDG_CACHE_HOME:-$HOME/.cache}/lock-covers"

# Covers that live on the web are kept, a few at a time
cover() {
    local file
    case "$art" in
        file://*)
            file=$(printf '%b' "${art#file://}" | sed 's/%\([0-9A-Fa-f][0-9A-Fa-f]\)/\\x\1/g')
            file=$(printf '%b' "$file") ;;
        https://*)
            file="$covers/$(printf '%s' "$art" | sha1sum | cut -d' ' -f1)"
            if [ ! -s "$file" ]; then
                mkdir -p "$covers"
                curl -sfL --max-time 5 --max-filesize 5000000 -o "$file.new" -- "$art" && mv "$file.new" "$file"
            fi ;;
    esac
    [ -s "$file" ] && square "$file" || echo "$HOME/.config/hypr/assets/blank.png"
}

# The middle of the image: hyprlock would draw a wide one under the title next to it
square() {
    local out
    out="$covers/$(stat -c '%n %Y %s' -- "$1" | sha1sum | cut -d' ' -f1).square.png"
    if [ ! -s "$out" ]; then
        mkdir -p "$covers"
        find "$covers" -type f -mtime +7 -delete
        magick "$1[0]" -gravity center -extent '1:1' -resize '256x256>' "png:$out.new" 2>/dev/null && mv "$out.new" "$out"
    fi
    [ -s "$out" ] && echo "$out" || echo "$1"
}

case "$1" in
    title)  trunc "$title" 40 ;;
    artist) echo "$(trunc "$artist" 44)${artist:+$([ "$status" = Paused ] && echo '  ·  paused')}" ;;
    art)    cover ;;
esac
