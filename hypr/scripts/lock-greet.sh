#!/usr/bin/env bash
# "Good evening, <first name>" for the lock screen.

name=$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1 | awk '{print $1}')
name=${name:-$USER}
name=${name^}

hour=$(date +%-H)
if   [ "$hour" -lt 5 ];  then part="Good night"
elif [ "$hour" -lt 12 ]; then part="Good morning"
elif [ "$hour" -lt 18 ]; then part="Good afternoon"
else                          part="Good evening"
fi

echo "$part, $name"
