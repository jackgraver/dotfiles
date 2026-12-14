#!/usr/bin/env bash
# Turn window borders on (1px) or off. Edits the line marked "toggle-border" in hyprland.lua, then reloads.
cfg="$HOME/.config/hypr/hyprland.lua"

if grep -qE 'border_size = 0, -- toggle-border' "$cfg"; then
    sed -i -E 's/border_size = 0, -- toggle-border/border_size = 1, -- toggle-border/' "$cfg" && echo "borders on"
else
    sed -i -E 's/border_size = [0-9]+, -- toggle-border/border_size = 0, -- toggle-border/' "$cfg" && echo "borders off"
fi
hyprctl reload >/dev/null
