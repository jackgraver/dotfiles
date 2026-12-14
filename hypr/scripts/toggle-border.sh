#!/usr/bin/env bash
# Turn window borders on (2px) or off. Edits hyprland.lua, then reloads Hyprland.
cfg="$HOME/.config/hypr/hyprland.lua"

if grep -qE '^\s*border_size = 0,' "$cfg"; then
    sed -i -E 's/^(\s*border_size = )0,/\12,/' "$cfg" && echo "borders on"
else
    sed -i -E 's/^(\s*border_size = )[0-9]+,/\10,/' "$cfg" && echo "borders off"
fi
hyprctl reload >/dev/null
