#!/usr/bin/env bash
# Builds vinput (needs gcc, wayland-scanner, wayland-client and xkbcommon headers)
set -e
cd "$(dirname "$0")"
for p in wlr-virtual-pointer-unstable-v1 virtual-keyboard-unstable-v1; do
    wayland-scanner client-header $p.xml $p-client-protocol.h
    wayland-scanner private-code $p.xml $p-protocol.c
done
gcc -O2 -Wall -o vinput vinput.c *-protocol.c $(pkg-config --cflags --libs wayland-client xkbcommon)
