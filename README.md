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

## Trying a worktree

`bin/dots` (→ `~/.local/bin/dots`) makes the changes in a worktree live, committed or not,
by pointing the links at it. The shell reloads in place; if something doesn't load, everything
goes back as it was.

- `dots`: pick from a list (Tab marks several)
- `dots try pomodoro`: any part of a worktree's name; `dots try network pomodoro` merges two
- `dots sync`: load it again, with newer edits
- `dots back`: main again

A live worktree is locked, so it can't be removed by accident. `links` lists what is linked where.

## Credits

The island's mode switching, bump animation and spring values are adapted from
[DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell) (MIT).

## Install

`./install.sh` symlinks everything into `~/.config` (existing files are kept as `.bak.<time>`)
and enables hypridle (locking and sleep), hyprpolkitagent, voxtype, herdr-sessions and
`pull-mains.timer` (fast-forwards the main checkout of every j-cicd project every 15 minutes).
Also covered: `git/ignore` and the user systemd units
in `systemd/user/`.

Desktop: hyprland, uwsm, quickshell, foot, kitty, rofi, nautilus, gnome-control-center,
adw-gtk3-theme, hyprpolkitagent, playerctl, wl-clipboard, wtype, jq, voxtype, keyd, starship,
neovim; hypridle, hyprlock and satty from the `nett00n/hyprland` COPR. Fonts: JetBrains Mono,
Adwaita Sans, Font Awesome 7, Symbols Nerd Font Mono.

Shell tools: `sudo dnf install fastfetch zoxide fzf fd-find eza`. The first `nvim`
start downloads its plugins, language servers and parsers into `~/.local/share/nvim`.
