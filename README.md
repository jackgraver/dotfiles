# dotfiles

My Fedora + Hyprland setup. Each folder is symlinked into `~/.config/`:

- `hypr/` → `~/.config/hypr` (Hyprland config, Lua)
- `quickshell/` → `~/.config/quickshell` (bar + dynamic island, run with `qs`)
- `waybar/` → `~/.config/waybar` (old bar, kept for reference; no longer started)
- `foot/`, `fastfetch/`, `starship.toml` (terminal, its greeting, and the prompt)
- `nvim/` → `~/.config/nvim` (LSP, highlighting, completion, fuzzy finder; colours in `nvim/colors/dusk.lua`)
- `bash/rc.sh` → `~/.bashrc.d/dotfiles.sh`, `bash/inputrc` → `~/.inputrc` (history, aliases, Tab completion)

## Credits

The island's mode switching, bump animation and spring values are adapted from
[DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell) (MIT).

## Install

`./install.sh` symlinks everything into `~/.config` (existing files are kept as `.bak`).
Also covered: `git/ignore` and the user systemd units
in `systemd/user/` (enable with `systemctl --user enable --now herdr-sessions`).

Shell tools: `sudo dnf install fastfetch zoxide fzf fd-find eza`. The first `nvim`
start downloads its plugins, language servers and parsers into `~/.local/share/nvim`.
