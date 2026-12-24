#!/usr/bin/env bash
# Symlink this repo's configs into ~/.config. Existing files are moved to *.bak.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

# link <path in repo> [destination, default ~/.config/<path>]
link() {
  local src="$repo/$1" dst="${2:-$cfg/$1}"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ ! -L "$dst" ]; then mv "$dst" "$dst.bak"; fi
  ln -sfn "$src" "$dst"
  echo "linked $dst"
}

for p in hypr quickshell waybar foot fastfetch nvim starship.toml git/ignore \
         systemd/user/hc-web.service systemd/user/herdr-sessions.service \
         systemd/user/voxtype.service.d; do
  link "$p"
done

link bash/rc.sh "$HOME/.bashrc.d/dotfiles.sh"
link bash/inputrc "$HOME/.inputrc"
