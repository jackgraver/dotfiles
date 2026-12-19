# Quickshell handoff (2026-12-15)

Where the shell stands, how we work on it, and what's next. Read this before
continuing; delete it once it's no longer useful.

## How we work

- Edit **directly in the main checkout** (`~/dotfiles`), uncommitted, so changes
  go live (`~/.config/quickshell` → `~/dotfiles/quickshell`). Don't ask about
  committing; the user will say when.
- Don't hand screenshots to the user; checking things yourself is fine.
- **Tests leave no trace.** `services/TestMode.qml`: the e2e calls
  `qs ipc call test start` before each test (and `stop` when the run ends, however
  it ends; it also ends by itself after 2 min; it survives shell reloads). Every store
  that saves to disk must skip writing while `TestMode.on`, and act on
  `TestMode.ended` (reload from disk; a missing file means empty), never on `on`
  changing: a reload restoring `on` isn't a test starting.
  The e2e never clicks a notification showing in the island, and never clicks inside
  the dashboard body: its Lock and Suspend buttons act on the real machine even from
  the test compositor.
- PersistentProperties: typed values only (`list<string>`, `bool`, …). A `var` holding a
  JS array comes back empty after a reload (it belonged to the old shell's engine).
- After every change: make sure the live shell reloaded (below), then run
  `test/motion-lint.sh` and `test/run` before reporting back.
- `test/run` (unit + e2e; `test/run clipboard`, `--grep @motion`, `--list`; see
  `test/FRAMEWORK.md`) runs the e2e in a hidden nested Hyprland by default, against a
  snapshot of the shell next to `test/` taken at the start (`--shell DIR` for another,
  e.g. a worktree's), so the user's pointer, keyboard and desktop are untouched.
  `--live` runs on the real desktop instead (moves the real mouse; stops if they touch
  it). Several runs at once are fine (each marks its own compositor). Run it as
  `/home/jack/dotfiles/quickshell/test/run` (no pipes). A failed e2e test leaves a
  snapshot of the island, its state and the log tail in `test/artifacts/`.
- `test/mutants` puts real bugs back into a copy of the shell and checks the tests
  fail for each: add a mutant for every bug fixed.

## Layout

```
shell.qml                          one bar + one island per screen
Theme.qml  Motion.qml  MOTION.md   design: colours/fonts, motion values + principles
Fade.qml Feedback.qml Spring.qml   motion building blocks (use these, never bare numbers)
components/  Icon, Level, Card, Orb       shared widgets
services/    Notifs, Clipboard,    notification server, clipboard history, Battery (no UI);
             TestMode              test mode
bar/         Bar, Workspaces, Tray, Pill, Quiet, Batteries + BatteryRow, Volume + AudioPanel,
             Power, BarPanel (a pill growing into a panel, own layer window like the island's)
island/      IslandWindow, Island, Card, RunCard, AppsCard, ClipCard, match.js, calc.js,
             Dash, Calendar,
             MediaRow, MediaButton, QuickButton
test/        run, motion-lint.sh, lib/ (framework), e2e/ and unit/ *.test.ts
```

Folders import the root with `import qs` and each other with `import qs.<folder>`.
Rule: a widget lives with its only user; it moves to `components/` once a second
part needs it. The island stays a sibling of `bar/` (own window, own state).

## Key ideas in the island

- **Modes** (`isl.mode`): dash > notif > media (hover + player, unless `holdMedia`)
  > volume flash > idle. `holdMedia` keeps the media card away after a notification
  ends or the dashboard closes while the pointer is still on the island; it clears
  when the pointer leaves.
- **Input region** (`maskBox`): starts at the screen's top edge (the pixels above
  the pill count as the island); while the dashboard is open it reaches
  `reach` (80px) past it. The root `HoverHandler` covers that whole region;
  leaving it for `Motion.leaveGrace` (250ms) closes the dashboard. Opening from
  the bell doesn't close until the pointer has been inside once.
- **Cards** (`components/Card.qml`, also used by the bar's panels): each piece of content has one 0–1 `progress`
  that drives opacity, visibility and input. It rises with the island's growth
  from `Motion.revealFrom` (75%) of the way to fitting the card, only ever rises
  while active (no flicker from the spring's bounce), and fades out with `Fade`.
  `enabled: active`, so a leaving card takes no clicks.
- **Motion**: all durations/springs/dwell times live in `Motion.qml`, named by
  intent; `MOTION.md` has the principles (nothing moves on its own, data doesn't
  bounce, content waits for its container, …).
- Media progress: the position is polled from the moment the card is asked for
  (`triggeredOnStart`), so the bar is right before it fades in.

## Testing and debugging the live shell

- Claude's shell lacks the session env. Borrow it from the running qs:
  `eval "$(tr '\0' '\n' < /proc/$(pgrep -x qs|head -1)/environ | grep -E '^(HYPRLAND_INSTANCE_SIGNATURE|WAYLAND_DISPLAY|XDG_RUNTIME_DIR|DBUS_SESSION_BUS_ADDRESS)=' | sed 's/^/export /')"`
- IPC: `qs ipc --pid <pid> call island state` (mode, hover, dash, card progress,
  shape, mask) and `... call island notes` (current notifications). `qs ipc -i`
  doesn't find the instance; `--pid` does.
- Pointer: `dotool` (`dotoold` + `dotoolc`, `mouseto` takes 0–1 fractions).
  `hyprctl dispatch movecursor` doesn't parse on Hyprland 0.57 (Lua config) and
  wouldn't send pointer events anyway.
- **Reload gotcha**: replacing a file (`mv`, `sed -i`, `git checkout`) makes qs's
  watcher lose it. `touch quickshell/shell.qml` forces a reload; confirm with
  "Configuration Loaded" at the end of
  `/run/user/1000/quickshell/by-id/<instance>/log.log` (find it via
  `ls -l /proc/<pid>/fd | grep log.log`). For a clean error check:
  `timeout 4 qs -p ~/dotfiles/quickshell` (starts a second, Hyprland-less copy
  briefly; ignore its env warnings).
- Never run `qs kill; qs -d` from Claude's shell: it can't see the real instance
  and starts a broken second one. The user restarts from their own terminal.

## Open issues

- **Test framework**: built (`test/FRAMEWORK.md`); headless is the default. Not tested:
  a leaving card taking clicks (`enabled: active`): no clickable dashboard part sits
  under an incoming card today, and clicking into the dashboard is unsafe (above).
- **Auto-paste**: Super+V's Enter pastes (Ctrl+Shift+V for terminals, Ctrl+V
  otherwise). The terminal path passes in the e2e; the non-terminal (Ctrl+V) path
  is untested.

- **e2e flake, solved**: after a config reload, notifications kept across it
  (`keepOnReload`) came back through `onNotification` and popped up again, so the
  first click opened that note instead of the dashboard. Kept ones
  (`n.lastGeneration`) now only go to the list; the e2e waits out a showing note
  rather than clicking it.
- **herdr "Claude Code finished" mid-turn**: herdr posts a toast + ding when
  Claude Code reports `done` (OSC 7501, built into Claude Code, no hooks). Found:
  a background job delays the "finished" notification until the job ends and
  Claude is woken again. The user's earlier mid-turn ones had no background jobs,
  so still unexplained. A logger (`notif-watch.sh` in the session scratchpad,
  stops by itself after an hour) logged status + notifications; ask the user for
  the time of the next early one. Watch status with `hc get <terminal>`.

## Decisions made

- Use open-source rices for *patterns*, not code: Caelestia (GPL-3.0, read at
  `caelestia-dots/shell`) gave the card-progress, motion-token, input-region and
  "opened by shortcut vs hover" ideas. Copying its code would make the dotfiles GPL.
- Rofi has no API (CLI, dmenu stdin/stdout, C plugins only; no headless filter).
  Keep it installed for `-dmenu` pickers (wifi, power menu, …).
- Build our own launcher in the island, and grow it from there.
- **"Mission control" means the island itself**, not a window overview: the pill
  is the quick way to do a bunch of things, extended as far as needed, while it
  stays fast and clean. No hyprexpo / hyprspace / workspace-grid overview.
  Every new ability is a provider or card in the island, held to the same
  speed and motion rules.

## Run a command (built)

`island/RunCard.qml`, mode `run`, opened by Super+X (`quickshell:run` global
shortcut in `shell.qml`, bound in `hypr/hyprland.lua`). Why: the user often has
to run a command themselves (sudo) and wanted a faster way than opening a terminal.
Enter opens it in a floating kitty (`island-run` window rule) with the command
shown dimmed at the top and a shell left open; Shift+Enter runs it in the island
and shows output + exit code. History: `Quickshell.statePath("run-history.json")`.
Autofocus comes from the HyprlandFocusGrab, not the layer's keyboard mode: the
window is OnDemand and the grab moves the keyboard to it. While typing, the grab
holds only the island's window; with the bar listed too the keys never arrive.
(Exclusive made Hyprland drop the grab at once.) Test focus with the pointer
over another app: with it on the island, hover focus hides the bug.

sudo/sudoedit/doas commands always go to the terminal, Shift+Enter included (the
user chose this over a password field in the island). If wanted later: make the
island the polkit agent (`Quickshell.Services.Polkit`, replacing hyprpolkitagent).

## App launcher (built)

`island/AppsCard.qml`, mode `apps`, Super+Space (`quickshell:apps`); rofi stays on
Super+R until the user is happy with it. Apps come from `DesktopEntries` (live),
ranked by `island/match.js` (exact > prefix > word start > initials > substring >
close-together letters; keywords/generic name/command count 0.7) plus launch counts
(`launch-counts.json`, skipped in test mode). Fixed 7-row list, so the island
doesn't resize while typing. `>` as the first key switches to run-a-command.
The island has one `tool` ("run", "apps" or "") for keyboard tools; a new tool is a
card + a `tool` value + a GlobalShortcut in `shell.qml` + a Hyprland bind.
Tests: `test/run match` for ranking; the e2e drives the card (never launches).
Not checked by eye by Claude (no grim): icon sizes, row look.

## Calculator and clipboard (built)

- **Maths in the run field**: `island/calc.js` (own parser, never eval; tests in
  `test/unit/calc.test.ts`). Anything that parses as arithmetic shows `= answer` while
  typing; Enter copies the answer. Commands never parse as maths. For units or
  conversions, `qalc` would be the next step (not installed).
- **Clipboard history**: `services/Clipboard.qml` watches copies (`wl-paste --watch`,
  text only, last 50, skips password-manager secrets), in memory only
  (PersistentProperties, typed list: survives reloads, not logout; e2e-tested). `island/ClipCard.qml`,
  Super+Shift+V (Super+V is toggle-floating). Enter makes it the copy (no
  auto-paste yet); Shift+Delete forgets one. In test mode the list is snapshotted
  and restored, and the e2e puts the clipboard back.
- No window switcher: the user switches with Super+1/2/3.

Next ideas: emoji, web search fallback.

Keep extending the island the same way (it is the "mission control"): each
ability is a provider or card, fast to open, keyboard-first, tested.

## Batteries pill (built)

`bar/Batteries.qml`, left of volume; click for a panel (name, level, charging, headset
time left; opening re-reads the headset). Data in
`services/Battery.qml`. Colours: warn ≤40%, alert ≤20%, critical ≤10%, cyan while
charging. On its cable the mouse is a USB device of its own and the kernel still says
"discharging", so a battery right under a USB interface counts as charging. Mouse (Logitech PRO X, HID++) from UPower: UPower guesses its
type from its interfaces and called it a keyboard after a re-plug, so HID++ batteries
count too. The PRO X 2 LIGHTSPEED headset (046d:0af7) isn't in UPower:
`headsetcontrol -b -o json` is polled every 5 min. Fedora's headsetcontrol 3.0.0 can't
read its battery; 4.4.0 is built into `~/.local/bin` (headers from a downloaded
hidapi-devel, not installed). A kernel driver for the headset was posted in Sept 2026:
once it lands the headset shows up in UPower and the poll can go.
