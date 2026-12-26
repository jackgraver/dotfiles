# A test framework for the shell ("Playwright for Quickshell")

Plan written 2026-12-15; steps 1–3 of "Order" built the same day. It replaced
`test/island-e2e.sh`, a single shell script that had grown to ~70 checks with fixed
sleeps, one exit trap and no way to run part of it.

## Using it

```
test/run                      everything: unit, then e2e
test/run clipboard run        some areas (a file's name in e2e/ or unit/), or unit / e2e
test/run --grep @motion       tests whose "area title" matches (regex, any case)
test/run --list               what would run
test/run --jobs 1             one compositor instead of 4 (easier to follow; --live always is)
test/run --bail               stop at the first test that fails
test/run --shell D            test the shell in folder D (default: the one next to test/)
test/run --live               e2e on the real desktop (real pointer) instead of hidden
test/mutants                  do the tests catch real bugs? (below)
```

A test is a file in `e2e/` or `unit/` named `<area>.test.ts`:

```ts
import { test, expect } from "../lib/index.ts";

test("typing ranks the match first", async ({ island }) => {
    await island.open("apps");
    await island.type("firef");
    await expect(island.apps.first, "Firefox comes first").toBe("Firefox");
});
```

- `expect(query, name?)` asks again until the check holds (3s); given a plain value it
  looks once. A named check prints `ok`/`FAIL` under the test. `expect.steady(query,
  name, ms)` must hold the whole time ("it stays open"). `.not`, `toBe` (deep),
  `toContain`, `toBeGreaterThan`, `toSatisfy`.
- The test gets `island` (page object: `open`, `type`, `press`, `pill()`, `box()`,
  `mode`, `card(name)`, `run.*`, `apps.*`, `clip.*`), `mouse`, `keyboard`,
  `clipboard`, `tmpdir()`, `terminal(cmd)`, `cleanup(fn)` and `skip(why)`.
- Each e2e test starts with test mode on and the island idle, pointer parked;
  whatever it registered is undone after it. The run puts back the clipboard and
  the pointer, and ends test mode.
- `record(ms, action)` + `cards(samples).onlyRises/endsAt/noOtherRises` for motion.
- `island.type`/`press` refuse unless the island has the keyboard.

## Goals

- Run all of it, one area (`test/run clipboard`) or matching tests (`--grep Esc`, tags
  like `@motion` in test names).
- Tests read like the steps a person takes: `await island.open("apps")`,
  `await keyboard.type("firef")`, `await expect(island.apps.first).toBe("Firefox")`.
- Every check waits until it's true or times out (`expect.poll`), not fixed sleeps:
  faster and less flaky.
- Whatever a test changes is put back however it ends: test mode, clipboard, pointer,
  windows it opened. Each test registers its own cleanup.
- A failure leaves evidence: a screenshot of the island, the IPC state, the tail of
  the shell's log, in `test/artifacts/<test>/`.
- Unit tests (ranking, maths) run anywhere; e2e needs the live session (or, later,
  a headless one).

## Layout

```
test/
  run                    entry point: test/run [area…] [--grep text] [--list]
  lib/
    runner.ts            finds, filters and runs the tests; prints; exit 0/1, 2 if stopped
    registry.ts          test(); report.ts: output; qmljs.ts: loads island/*.js
    shell.js             find the live qs, borrow the session env, ipc(), state()
    input.js             mouse.move/click, keyboard.press("super+v")/type() over dotool;
                         the "the user moved the mouse" guard built in (stops, not fails)
    island.js            page object: open(tool), close(), mode, card(name), pill
                         (positions from state), tool fields (text, results, selection)
    expect.js            expect.poll(fn).toBe(x) and friends, with timeouts
    fixtures.js          testMode, clipboard, pointer, windows: set up + always undone
    motion.js            sample(card, ms) → expect(samples).onlyRises() / reaches(1)
    artifacts.js         on failure: screenshot, state, log tail
  e2e/   hover, dashboard, run, maths, apps, clipboard .test.ts
  unit/  match, calc .test.ts
  artifacts/             (gitignored)
```

(The lib files are `.ts` as built.) The island side stays as it is: `IpcHandler`
targets `island` (state, tools), `test` (test mode). Added `island.snapshot(path)`: the island renders itself to a PNG
with `grabToImage`, so screenshots need no grim and show exactly the island.

## Language: TypeScript on Node (no build step)

Node 22 is installed and runs `.ts` directly (type stripping). Not only because
Playwright is TS:

- **The island's own logic is JS** (`match.js`, `calc.js`): tests import it directly.
  From Go or C++ they'd need a bridge.
- No install: Node runs it as is. async/await suits "do, then wait for".
- As built, the runner is our own (~150 lines), not `node:test`: one session for the
  whole run (dotool daemon, saved clipboard and pointer) with Node 22's runner needs
  global setup it only gets in 24, and "the user moved the mouse" must stop the run,
  not fail one test.
- Quickshell users write QML, whose logic is JS: the most familiar language for
  anyone else using it. Types make the API self-documenting if it's shared.

Considered:

- **Go**: a good fit for a runner CLI or the headless-compositor orchestration (one
  binary, easy process control), and familiar from j-cicd. Weaker for writing the
  tests themselves (verbose steps, can't import the island's JS). Could come back as
  the runner if this is ever packaged for others.
- **C++ inside Quickshell** (a `Quickshell.Testing` module, the Spix idea): full
  object access and synthetic input with no dotool. Most powerful, but means building
  and maintaining against Quickshell, ideally upstreamed. A later step, if ever.
- **QML tests running inside the shell** (Qt Quick Test style, `tryCompare`):
  synthetic Qt events skip the compositor, and most real bugs so far lived exactly
  there (input region, focus grab, layer keyboard focus, notifications re-arriving).
  Fine for component tests, not a replacement for outside-in e2e.

## Isolation: the test compositor (the default)

Tried and made the default 2026-12-15. `test/run` runs the e2e in a second Hyprland with
its own qs: the real desktop shows nothing, the real pointer and keyboard are never
touched, the user can keep working, and a run takes ~20s instead of ~40s. `--live`
runs on the real desktop (real media players and notifications, real monitors).

- **Not truly headless.** Hyprland 0.57.2 can't run headless alone: its headless backend
  has no GPU handle, so it dies with "no allocator available" unless a DRM session or a
  parent compositor provides one. (Hyprland's own test harness uses
  `HYPRLAND_HEADLESS_ONLY=1`, which is newer than 0.57.2.) So it's *nested*: the real
  Hyprland launches it (`hl.dsp.exec_cmd` with rules) as a floating 1920x1080 window on
  `special:island-test`, never shown, no focus taken. Frames and animations still run
  there (the @motion checks pass). The real Hyprland is found from its runtime folder
  (`$XDG_RUNTIME_DIR/hypr/*/hyprland.lock`), so no live shell is needed.
- **A snapshot of the shell.** Each run copies the shell (minus `test/`) to a temp
  folder at the start and runs qs from there: qs reloads on every save in its folder,
  and someone may be editing it during the run. A run tests what was on disk when it
  started. Its state files (history, counts) are the copy's, not the user's.
- **Several at once.** The e2e areas are spread over 4 compositors, so all of it takes ~40s
  instead of ~2 min. Each area's output is printed once its compositor is done.
- **Runs at the same time don't mix.** `headless/start.sh` marks the compositor and its
  qs with the run's token (`ISLAND_TEST=<token>`); a run only finds, talks to and stops
  its own. Also: private D-Bus (its notification server and tray don't take over the
  real ones), `HYPRLAND_NO_SD_*` (otherwise it exports its WAYLAND_DISPLAY to the user's
  systemd environment and starts hyprland-session.target). `headless/hyprland.lua`: the
  user's config minus its autostart, plus one output and `qs -p <snapshot>`.
- **Input: `headless/vinput`** (C, built on first use by `build.sh`): Wayland's virtual
  pointer and keyboard, over stdin like dotool. dotool can't reach a nested compositor
  (it reads no real devices); wtype types fine but its custom keymap never matches a
  bind, because Hyprland applies its own layout to every keyboard. vinput sends the
  standard us keymap and real key codes.
- **Media and notifications**: `headless/fake-player.py` is an MPRIS player on the
  private bus (`lib/media.ts`, `startPlayer()`); `notify-send` reaches the test qs. Tests
  that need these, or reload the shell, check `shell.isTest` and skip live.
- **Not isolated: the machine.** The nested qs runs in the user's login session, so its
  Lock/Suspend buttons, `systemctl`, `loginctl` and audio (pipewire) are the real ones.
  Tests never click inside the dashboard body.
- Stopped by SIGTERM to its own pid, checked for the token first. Never `hl.dsp.exit()`:
  sent to the wrong instance that ends the user's session.
- Live mode finds the user's qs by asking each one for the island's state (voxtype runs
  qs too; `qs ipc` exits 0 even for a missing target) and skips nested ones.
- Next, if wanted: a truly invisible host (cage/sway/weston headless, all in Fedora's
  repos, none installed) for Hyprland to nest in, or a newer Hyprland with headless-only.

## Do the tests catch bugs? (`test/mutants`)

`test/mutants [name…]` puts real bugs back into a copy of the shell, one at a time, and
runs the e2e against it (`--shell DIR`); every one must fail. Four run at once, and each
stops at the first test that fails twice in a row (once can be the machine being busy). A clean copy runs first
and must pass. Mutants live in `lib/mutants.ts`; add one when a bug is fixed. As of
2026-12-15, all 11 caught:

| mutant | caught by |
|---|---|
| hover-edge: input region starts at the pill, not the screen edge | top edge counts; clicking the top edge opens it |
| no-reach: no margin around the open dashboard | 40px to the side keeps it open |
| no-leave-grace: leaving closes the dashboard at once | clicking the date opens it (the compositor's brief leave closes it) |
| card-follows-spring: no only-rises guard on cards | the bar panels' @motion checks (their spring dips to 0.999) |
| card-follows-bouncy-spring: no guard + a bouncier spring | dash card only rises (dips listed) |
| grab-both-windows: focus grab holds the bar too while typing | typing fills the field |
| terminal-ctrl-v: terminals get Ctrl+V | Enter pastes into the window you were in |
| notification-repop: kept notifications pop up again after a reload | it doesn't show in the island again |
| no-hold-media: closing the dashboard brings the media card straight back | no media card while still on the island |
| test-writes-history: test mode saves commands to the history | the history file is untouched |
| clipboard-var-history: clipboard history in a `var` | the history survives the reload |

- The dashboard alone can't show the guard's job: `Motion.grow` overshoots (376px) and
  settles from above (370), and reopening it mid-close doesn't dip either (that test
  stays as a regression check). The bar panels' spring does dip. With damping 0.08 and
  the guard kept, the dashboard's @motion checks pass (control).
- Bugs the new tests found when first run: history and launch counts kept a test's
  changes when there was no file yet; clipboard history was lost on every reload (a
  `var` in PersistentProperties); a reload during a test wiped the clipboard history
  when the test ended.
- Not tested: a leaving card taking clicks (`enabled: active`). No clickable dashboard
  part sits under an incoming card today (the input region shrinks to the new card at
  once), and clicking into the dashboard could hit Lock or Suspend.

## Order

1. Port the current checks into the structure above (same coverage), with
   `expect.poll` instead of sleeps. Delete `island-e2e.sh` once it matches.
2. Failure artifacts (snapshot, state, log).
3. Tags and `--grep`; `test/run` shortcuts.
4. Headless Hyprland: done, the default (see "Isolation").
5. Maybe: golden screenshots for visual regression (hide the clock).

## What exists already (searched 2026-12-15)

Nothing for Quickshell. Nearby:

- Qt level: [Squish](https://www.qt.io/quality-assurance/squish/platform-qt-gui-test-automation)
  (commercial, reads QML objects directly); [Spix](https://www.github.com/faaxm/spix)
  (KDAB, open source, RPC into a Qt app, but must be compiled into the app);
  [Qt Quick Test](https://doc.qt.io/qt-6/qtquicktest-index.html) (QML unit tests).
- Wayland level, headless compositors for GUI testing, several aimed at AI agents:
  [WayDriver](https://github.com/BohdanTkachenko/waydriver) (most Playwright-like:
  accessibility-tree selectors, auto-wait, screenshots/video; GTK + Mutter only),
  [wayharness](https://github.com/deniz-blue/wayharness),
  [Auto DE](https://github.com/quonic/auto-de), [vway](https://github.com/chpr8/vway).
  None mention layer-shell or Hyprland.

Ideas taken: object access over pixels (we have it: IPC state), auto-waiting checks
and readable steps (WayDriver), isolation in a hidden compositor (wayharness, vway).

## Lessons from the shell-script version

- Real input through the compositor finds the bugs: keep driving with dotool, not
  synthetic Qt events.
- Typing goes to whatever has the keyboard: never type unless the island has it;
  never press Enter where it could paste or run in the user's window.
- Never click the island while a notification shows (a click opens it).
- `wl-copy` stays running to serve the clipboard: start it with its output to
  /dev/null, or it holds the test's output pipe open.
- kitty asks before pasting several lines: paste one line in tests.
- The run must stop itself if the user touches the mouse, and say so.
- Auto mode allowed only `test/island-e2e.sh` by exact path
  (`~/dotfiles/.claude/settings.local.json`); `test/run` has no rule of its own yet.
