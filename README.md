# dotfiles

My Fedora + Hyprland setup. Each folder is symlinked into `~/.config/`:

- `hypr/` → `~/.config/hypr` (Hyprland config, Lua)
- `quickshell/` → `~/.config/quickshell` (bar + dynamic island, run with `qs`)
- `satty/` → `~/.config/satty` (the screenshot editor)
- `voxtype/config.toml` (dictation; needs `voxtype setup --download` and `voxtype setup vad` for its models)
- `waybar/` → `~/.config/waybar` (old bar, kept for reference; no longer started)
- `foot/`, `fastfetch/`, `starship.toml` (terminal, its greeting, and the prompt)
- `nvim/` → `~/.config/nvim` (LSP, highlighting, completion, fuzzy finder, VS Code colours)
- `bash/rc.sh` → `~/.bashrc.d/dotfiles.sh`, `bash/inputrc` → `~/.inputrc`, `bash/dir_colors` → `~/.dir_colors` (history, aliases, Tab completion and its colours)

## Credits

The island's mode switching, bump animation and spring values are adapted from
[DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell) (MIT).

## Install

`./install.sh` symlinks everything into `~/.config` (existing files are kept as `.bak.<time>`)
and enables hypridle (locking and sleep), hyprpolkitagent, voxtype and herdr-sessions.
Also covered: `git/ignore` and the user systemd units
in `systemd/user/`.

Desktop: hyprland, uwsm, quickshell, foot, kitty, rofi, nautilus, gnome-control-center,
adw-gtk3-theme, hyprpolkitagent, playerctl, wl-clipboard, wtype, jq, voxtype, keyd, starship,
neovim; hypridle, hyprlock and satty from the `nett00n/hyprland` COPR. Fonts: JetBrains Mono,
Adwaita Sans, Font Awesome 7, Symbols Nerd Font Mono.

Shell tools: `sudo dnf install fastfetch zoxide fzf fd-find eza`. The first `nvim`
start downloads its plugins, language servers and parsers into `~/.local/share/nvim`.
