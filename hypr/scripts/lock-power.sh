#!/usr/bin/env bash
# The lock screen's restart and power off buttons: the first click asks, a second one
# within 3 seconds does it (like the bar's power panel).
# Usage: lock-power.sh click|label reboot|poweroff

armed="$XDG_RUNTIME_DIR/lock-power-armed"
now=$(date +%s%3N)
read -r what at 2>/dev/null < "$armed"
is_armed() { [ "$what" = "$1" ] && [ $((now - ${at:-0})) -lt 3000 ]; }

case "$1" in
    click)
        if is_armed "$2"; then
            rm -f "$armed"
            exec systemctl "$2"
        fi
        echo "$2 $now" > "$armed"
        # USR2 has hyprlock draw its labels again: now, and once the time is up
        pkill -USR2 -x hyprlock
        sleep 3.1
        pkill -USR2 -x hyprlock ;;
    label)
        [ "$2" = reboot ] && glyph=$'\uf01e' || glyph=$'\uf011'
        if is_armed "$2"; then
            echo '<span foreground="#ff9e7a" font_family="Adwaita Sans" weight="bold" size="80%">Again?</span>'
        else
            echo "<span weight=\"900\">$glyph</span>"
        fi ;;
esac
