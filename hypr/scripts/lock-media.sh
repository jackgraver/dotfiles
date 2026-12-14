#!/usr/bin/env bash
# Now-playing line for the lock screen. Prints "Nothing playing" when idle.
# Usage: lock-media.sh title|artist|status

status=$(playerctl status 2>/dev/null)
if [ -z "$status" ] || [ "$status" = "Stopped" ]; then
    case "$1" in
        title) echo "Nothing playing" ;;
        *) echo "" ;;
    esac
    exit 0
fi

case "$1" in
    title)  playerctl metadata --format '{{ trunc(title, 32) }}' ;;
    artist) playerctl metadata --format '{{ trunc(artist, 36) }}' ;;
    status) [ "$status" = "Playing" ] && echo "▶ PLAYING" || echo "❚❚ PAUSED" ;;
esac
