#!/usr/bin/env bash
# Symlink this repo's configs into ~/.config. Existing files are moved to *.bak.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

link() {
  local src="$repo/$1" dst="$cfg/$1"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then mv "$dst" "$dst.bak"; fi
  ln -sfn "$src" "$dst"
  echo "linked $dst"
}

for p in hypr quickshell waybar foot starship.toml git/ignore \
         systemd/user/hc-web.service systemd/user/herdr-sessions.service \
         systemd/user/voxtype.service.d; do
  link "$p"
done
