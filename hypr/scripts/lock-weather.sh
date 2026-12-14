#!/usr/bin/env bash
# Weather for the lock screen from wttr.in, cached for 30 minutes.
# Location comes from your IP; set WEATHER_LOCATION (e.g. "Toronto") to pin it.
# Usage: lock-weather.sh temp|desc

cache="${XDG_CACHE_HOME:-$HOME/.cache}/lock-weather"
loc="${WEATHER_LOCATION:-}"

if [ ! -s "$cache" ] || [ -n "$(find "$cache" -mmin +30 2>/dev/null)" ]; then
    mkdir -p "$(dirname "$cache")"
    data=$(curl -sf --max-time 5 "https://wttr.in/${loc// /+}?format=%t|%C|%l" 2>/dev/null)
    [ -n "$data" ] && printf '%s' "$data" > "$cache"
fi

[ -s "$cache" ] || { [ "$1" = temp ] && echo "--" || echo "Weather unavailable"; exit 0; }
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

case "$1" in
    temp) echo "<span font_family=\"Font Awesome 7 Free\" weight=\"900\" size=\"80%\">$(icon)</span>  ${temp#+}" ;;
    desc) echo "$desc${place:+ · ${place%%,*}}" ;;
esac
