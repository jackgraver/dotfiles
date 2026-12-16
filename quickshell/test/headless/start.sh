#!/usr/bin/env bash
# Starts the test compositor: a second Hyprland with its own shell, on a private
# D-Bus (so its notification server and tray don't take over the real ones), and
# without telling systemd about itself (it would point the real session's apps at it).
# ISLAND_TEST marks its processes with the run's token (ISLAND_TEST_RUN), so a live run
# never mistakes its qs for the real one, and runs at the same time never mix.
exec env -u HYPRLAND_INSTANCE_SIGNATURE -u DISPLAY ISLAND_TEST="${ISLAND_TEST_RUN:-1}" \
    HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_TARGET=1 HYPRLAND_NO_CRASHREPORTER=1 \
    dbus-run-session -- Hyprland -c "$(dirname "$(realpath "$0")")/hyprland.lua"
