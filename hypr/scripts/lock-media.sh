#!/usr/bin/env bash
# Now-playing lines for the lock screen.
# Usage: lock-media.sh title|artist|status

status=$(playerctl status 2>/dev/null)
if [ -z "$status" ] || [ "$status" = "Stopped" ]; then
    case "$1" in
        title)  echo "Nothing playing" ;;
        status) echo "MEDIA" ;;
        *)      echo "" ;;
    esac
    exit 0
fi

case "$1" in
    title)  playerctl metadata --format '{{ trunc(title, 32) }}' ;;
    artist) playerctl metadata --format '{{ trunc(artist, 36) }}' ;;
    status)
        state=$([ "$status" = "Playing" ] && echo "PLAYING" || echo "PAUSED")
        pos=$(playerctl metadata --format '{{ duration(position) }} / {{ duration(mpris:length) }}' 2>/dev/null)
        echo "$state${pos:+  ·  $pos}" ;;
esac
