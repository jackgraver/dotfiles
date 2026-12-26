# Working in this repo

The configs in `~/.config` are links into this repo (listed in `links`), so whatever they
point at is the user's running desktop. Work in a worktree and leave the main checkout alone.

The user tries your changes with `dots` (`bin/dots`), which points the links at a worktree.
It takes uncommitted edits as they are, so there is nothing to commit or copy first.

- When something is ready to look at, end with the command: `dots try <your worktree>`.
- Don't run `dots try`, `sync` or `back` yourself unless asked: it changes the user's desktop,
  and another session's worktree may be live. `dots ls` is safe; `*` marks what is live.
- While yours is live, your edits show as you save them. Keep it loading, and don't rebase,
  merge, stash or switch branches in it: quickshell 0.2.1 crashes when several of its files
  change at once. Ask the user to run `dots back` first.
- A live worktree is locked. If `git worktree remove` refuses, ask for `dots back`; never force it.
- A new config needs a line in `links`, or nothing links it.
