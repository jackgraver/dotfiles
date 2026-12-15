# dotfiles

My Fedora + Hyprland setup. Each folder is symlinked into `~/.config/`:

- `hypr/` → `~/.config/hypr` (Hyprland config, Lua)
- `quickshell/` → `~/.config/quickshell` (bar + dynamic island, run with `qs`)
- `waybar/` → `~/.config/waybar` (old bar, kept for reference; no longer started)

## Credits

The island's mode switching, bump animation and spring values are adapted from
[DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell) (MIT).

## Install

`./install.sh` symlinks everything into `~/.config` (existing files are kept as `.bak`).
Also covered: `foot/`, `starship.toml`, `git/ignore` and the user systemd units
in `systemd/user/` (enable with `systemctl --user enable --now herdr-sessions`).
