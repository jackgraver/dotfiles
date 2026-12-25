#!/usr/bin/env bash
# Weather for the lock screen from wttr.in, cached for 30 minutes.
# Location comes from your IP; set WEATHER_LOCATION (e.g. "Toronto") to pin it.
# Usage: lock-weather.sh line

cache="${XDG_CACHE_HOME:-$HOME/.cache}/lock-weather"
loc="${WEATHER_LOCATION:-}"

if [ ! -s "$cache" ] || [ -n "$(find "$cache" -mmin +30 2>/dev/null)" ]; then
    mkdir -p "$(dirname "$cache")"
    # Two screens ask at once: the second waits here, then finds the first one's answer
    exec 9> "$cache.lock"
    flock 9
fi
if [ ! -s "$cache" ] || [ -n "$(find "$cache" -mmin +30 2>/dev/null)" ]; then
    data=$(curl -sf --max-time 5 "https://wttr.in/${loc// /+}?format=%t|%C|%l" 2>/dev/null)
    if [ -n "$data" ]; then
        printf '%s' "$data" > "$cache.new" && mv "$cache.new" "$cache"
    fi
fi

# Offline for hours: the last weather isn't the weather
[ -s "$cache" ] && [ -z "$(find "$cache" -mmin +180)" ] || exit 0
IFS='|' read -r temp desc place < "$cache"
desc=$(echo "$desc" | xargs)

# Font Awesome glyph for the condition
icon() {
    local d=${desc,,} hour
    hour=$(date +%-H)
    case "$d" in
        *thunder*)                    printf '' ;;
        *snow*|*sleet*|*blizzard*)    printf '' ;;
        *rain*|*drizzle*|*shower*)    printf '' ;;
        *fog*|*mist*|*haze*)          printf '' ;;
        *partly*)                     printf '' ;;
        *cloud*|*overcast*)           printf '' ;;
        *)  if [ "$hour" -ge 19 ] || [ "$hour" -lt 6 ]; then printf ''; else printf ''; fi ;;
    esac
}

echo "<span font_family=\"Font Awesome 7 Free\" weight=\"900\">$(icon)</span>   ${temp#+}   ·   $desc"
