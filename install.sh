#!/usr/bin/env bash
# Symlink this repo's configs into ~/.config. Existing files are moved to *.bak.<time>.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

# link <path in repo> [destination, default ~/.config/<path>]
link() {
  local src="$repo/$1" dst="${2:-$cfg/$1}"
  mkdir -p "$(dirname "$dst")"
  if [ "$(readlink "$dst")" != "$src" ] && { [ -e "$dst" ] || [ -L "$dst" ]; }; then
    mv "$dst" "$dst.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  ln -sfn "$src" "$dst"
  echo "linked $dst"
}

for p in hypr quickshell waybar foot fastfetch nvim satty starship.toml git/ignore voxtype/config.toml \
         systemd/user/hc-web.service systemd/user/herdr-sessions.service \
         systemd/user/voxtype.service.d; do
  link "$p"
done

link bash/rc.sh "$HOME/.bashrc.d/dotfiles.sh"
link bash/inputrc "$HOME/.inputrc"
link bash/dir_colors "$HOME/.dir_colors"

# hypridle is what locks (Super+L too), turns the screen off and sleeps
systemctl --user daemon-reload
for unit in hypridle hyprpolkitagent voxtype herdr-sessions; do
  if systemctl --user cat "$unit.service" >/dev/null 2>&1; then
    systemctl --user enable "$unit.service"
  else
    echo "not installed, skipped: $unit"
  fi
done
