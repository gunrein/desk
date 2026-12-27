# desk

`desk` is a personal tool directed by me but written by agents.

`desk` is a tool that combines a text editor, a file browser, and a git
tool under one navigation key set. The command is `desk`. It is written in
[Cinch](https://cinch.systems).

This file records the requirements and decisions agreed so far, and what
is built.

## Status

Built and working:

- The pure core (`src/desk/core.cinch`): state, actions, messages, effects,
  the action table, key lookup and menus.
- The file browser: Miller columns with a plain-text preview, hidden files
  off by default. `J` or `pgdown` and `K` or `pgup` scroll the preview by
  half a pane; the preview of another row starts at its top.
- The git view (`2`; `1` returns to the files): the staged and unstaged
  changes on the left, and the diff of the selected change on the right.
  `s` stages the selected path, `u` unstages it, and `c` opens a one-line
  commit message; `enter` commits the staged changes. The message is kept
  until git has taken it, so a commit that a hook refuses loses nothing.
  A rename is one row, and is staged and unstaged as a whole. The diff
  scrolls with the same keys as the preview.
- The editor (`l` or `enter` on a file; `3` returns to the open file). A
  file is always being typed in: there is no second state. Its commands
  are chords, and Command works in place of Control:
  - `esc` goes back to the files, keeping the unsaved text. `ctrl+1`,
    `ctrl+2` and `ctrl+3` show the files, git and the editor.
  - `ctrl+s` saves. `ctrl+w` closes the file and is refused while it has
    unsaved changes; `ctrl+shift+w` closes it and discards them. `desk`
    refuses to quit while a file has unsaved changes.
  - `ctrl+z` undoes and `ctrl+y` or `ctrl+shift+z` redoes. A run of
    typing or of erasing is one step; a new line or a paste is a step of
    its own.
  - Shift with an arrow, `home`, `end`, `pgup` or `pgdown` selects.
    `ctrl+a` selects everything. Typing, `backspace` and `delete` replace
    or remove the selection.
  - `ctrl+c` copies, `ctrl+x` cuts and `ctrl+v` pastes what was copied in
    `desk`.
  - `ctrl+f` finds: the first match is selected as the text is typed,
    `enter` goes to the next and round to the top, and `esc` ends the
    search with the match selected. `ctrl+g` finds the next match after
    that.
  - With Control or Command, left and right go to the ends of the line
    and up and down to the ends of the file.
- What is shown follows the disk. Every two seconds `desk` reads again
  what the screen needs (the listings, the previewed file, the git
  status and diff) and the open file. An open file with no unsaved
  changes takes the new contents and keeps its place; one with unsaved
  changes is left alone: the bar says once that it changed on disk, and
  the editor's title says so for as long as it is true.
- `/` filters the focused list in both views. `enter` keeps the filter
  and `esc` clears it.
- The hint bar, the "what can I do here?" menu (`space`) and the list of
  all actions (`?`). The resting bar of the files and git views and both
  menus are computed from the action table. The bars of the editor, of
  find and of the commit message are written out by hand in
  `src/desk/view.cinch`. An action that cannot run is shown with its
  reason. A menu shows, beside each action, the key that performs it
  where the person is: in the editor `ctrl+1`, not `1`, which would type.
- Each message is a transaction (`src/desk/shell.cinch`): a key, a paste
  or an outside request is taken through to the end of everything it
  causes, effects and their results included, before the next is looked
  at. The result of a save carries the text that was written, and only
  that text counts as saved.
- The socket and the outside commands (`src/desk/socket.cinch`,
  `src/desk/remote.cinch`). A caller that is slow or silent does not hold
  up `desk`; it is dropped after five seconds without progress.
  - `desk do NAME [count=N]` performs an action and prints `{"ok":true}` or
    the reason it was refused.
  - `desk inspect` prints the state as JSON: directory, selection, cursor.
  - `desk actions` prints every action as JSON, with its keys, and whether
    it can run now and why not.
  - The exit status is 0, 1 if the request was refused, or 2 if no `desk`
    answered. That last error goes to standard error. A `desk` that is
    stopped, or busy for more than ten seconds (a slow commit hook), counts
    as not answering; it may still perform the request when it comes back.
  - An action that cannot run where `desk` is now is refused with the
    reason. None is dropped in silence.
- The effect gate (`src/desk/gate.cinch`). Each effect is checked against
  who caused it. Anyone may read. An outside caller may not edit text,
  discard a file's changes or use the clipboard. Only the keyboard may
  save a file, change the repository (stage, unstage, commit) or quit
  `desk`; an outside caller is refused with the reason. The actions that
  type and erase are refused too, although no request can name them yet. The rule is applied
  to what a request will really do, so a menu is no way round it. These
  rules are placeholders to show the mechanism.
- One place that starts a process: `run-script` in
  `src/desk/effects.cinch`. Git is the only program it runs, through
  `/bin/sh` so that git's errors are captured and do not reach the screen.
- 208 tests of the core, the view and the request handler
  (`src/test.cinch`), and 25 of the shell with real files, a real git
  repository and a real socket (`src/test-shell.cinch`). The event loop
  and the terminal have no tests.

Limits of the editor:

- No syntax colour, no movement or selection by word, no replace, and no
  search backwards. Search matches exact text, capitals included.
- Copy also asks the terminal to put the text on the system clipboard
  (escape sequence OSC 52). This works in Rex from a focused pane, as
  reported in use. It did not work in a test from a pane without focus.
  A paste from the terminal goes into the text.
- With Control, left and right go to the ends of the line, as Command
  does on a Mac. On Linux, Control with an arrow usually moves by word.
- Undo keeps the last 500 steps of each open file and is lost when the
  file is closed.
- `tab` types two spaces.
- A file opens only if the preview could read it: an ordinary file of
  text in UTF-8, up to 256 KB.
- Before a save, the file on disk is compared with the text that was read
  or last written. If it differs, or the file is gone, nothing is written
  and the bar says so; saving again overwrites it. `desk` cannot show the
  two versions together.
- Saving writes the file in place, not through a temporary file.
- Line endings are kept: a file with any carriage return is written with
  carriage returns on every line, and a missing final newline stays
  missing.
- A character wider than one column (some emoji, Chinese, Japanese and
  Korean text) puts the cursor in the wrong place on its line. A tab in a
  file is drawn as one space.
- A line wider than the window scrolls every line sideways together.
- Each edit copies the list of lines, so a file of many thousands of
  lines will feel slow.
- A change in the git view cannot be opened in the editor yet.

Limits of the git view:

- It works on whole paths. Staging a hunk or a line, branches, the log,
  stashes, amending and pushing are not built.
- The commit message is one line, and the field only appends and erases
  at the end. A message with a body needs the editor.
- A commit runs `git commit -m`, so hooks and signing run as configured.
  A signing program that asks for a passphrase in the terminal would
  write over the screen; this has not been tried.
- An untracked file has no diff until it is staged.
- Unstaging uses `git restore --staged`, which fails in a repository with
  no commit.
- A failure shows git's exit status and one line of what it said: git's
  own error, or else the last line. The rest is not shown.
- `desk` waits for git, so a slow commit hook holds up the screen.
- Reading again every two seconds runs `git status` and `git diff` that
  often while the git view is shown, which may be slow in a very large
  repository. They take no optional locks, so they do not get in the way
  of another git. The diff is git's own: a configured external diff
  program is not run.
- In the file browser the same reading lists three directories (the
  current one, its parent and a previewed one) and looks at every entry
  of each, which may be slow in a directory of many thousands of files.
- Checked on screen with keys sent by Rex, against a scratch repository.

Limits of the socket:

- macOS on Apple silicon only: finding out what is at the socket's path
  reads the layout of `struct stat` there. It binds libc directly, with a non-blocking listener polled
  once per pass of the event loop, because the standard library's `accept`
  blocks.
- One socket per user: `desk.sock` in `$TMPDIR`, or the path in `DESK_SOCKET`.
  A caller whose `TMPDIR` is not the one `desk` started with, such as an
  agent in a sandbox, finds no `desk` unless both are given the same
  `DESK_SOCKET`.
  The most recently started `desk` owns it, and an older one leaves it
  alone when it quits. Anything at that path that is not a socket (a
  file, a named pipe) is not replaced; `desk` then says that outside commands are off. Choosing among several running
  instances by project directory is not built.
- `desk actions` reports whether an action's precondition holds, not whether
  the caller is permitted to perform it.

Not built yet:

- `desk events`, which needs a connection that stays open.
- Proofs, property tests and models. See "Cinch toolchain" below.
- Opening a change from the git view in the editor, and the other limits
  listed above.

## Building and running

You need:

- macOS on Apple silicon.
- `git` and `jq`.
- A nightly `cinch`, used only as the seed that builds the toolchain.
- The Cinch toolchain and the `terminal-ui` package, built from source
  under `vendor/` (ignored by git). `src/terminal-ui` and
  `src/terminal-ui.cinch` are links into `vendor/`, so they point nowhere
  in a fresh clone until this step is done.

To build the toolchain, from the root of this repository:

```sh
git clone --depth 1 https://github.com/iand675/cinch.git vendor/cinch
cd vendor/cinch
git fetch --depth 1 origin $(jq -r .revision compiler/pins/stage0.lock.json)
CINCH_SHARED_CACHE="$PWD/build/shared-cache" tooling/bootstrap.sh build \
  --stage 3 --no-pgo --seed-stage3 "$(command -v cinch)"
mkdir -p ../pinned
git archive $(jq -r .revision compiler/pins/stage0.lock.json) packages/terminal-ui \
  | tar -x -C ../pinned
cd ../..
```

Then:

```sh
./build.sh          # build bin/desk
./build.sh check    # type-check desk and both sets of tests
./build.sh test     # build and run both sets of tests
bin/desk [DIRECTORY]  # run; needs a terminal
bin/desk --help       # the commands
```

The socket tests bind a socket in `$TMPDIR`, so `./build.sh test` fails at
"a socket can be opened" where a sandbox forbids that.

## Cinch toolchain

What was learned while building:

- The installed nightly ships only the compiler. It has no standard
  library and no runtime, so it cannot build a program.
- The self-hosted compiler (`build/bootstrap/stage3/cinch`) builds a single
  source file. Its multi-file project path is wired only for its
  `hotpatch` and `cxx` commands, and `cinch pkg install` copied sources
  without compiling them.
- `build.sh` therefore uses the Rust seed compiler that the bootstrap
  builds (`build/bootstrap/library-provider/*/cinch`). It supports
  multi-file builds and checks types, effects and termination. It does not
  have `cinch test`, `cinch verify` or `cinch meta`, so proofs, property
  tests and models are not available to this project yet.
- The seed rejects `terminal-ui/async-app`, so `desk` imports the
  `terminal-ui` submodules directly, not the `terminal-ui` facade.
- `terminal-ui` is linked into `src/` by two symbolic links, because the
  compiler finds modules by path under the entry file's directory.
- The names `as` and `meta` are reserved words.
- `process/args` does not include the program name.
- A libc `write` given `bytes-data` of a buffer made in the same function
  sent zero bytes once the text passed a few hundred bytes. Passing the
  buffer to a separate function, as `terminal-ui` does, fixed it. The cause
  is not understood.

## Purpose

- A personal tool, and an exploration of Cinch.
- Take maximum advantage of Cinch's features.
- No configurability: there is no config file, and the keymap and action set
  are fixed at compile time.

## Decided

This section records the design that was agreed, in the present tense,
whether or not it is built. "Status" above says what exists. Not built:
panes, splits and tabs (`pane.split`), the branch in a pane's title,
nested menus and their breadcrumb, the gate's "ask" answer, per-caller
capabilities beyond keyboard and outside, proposals from an agent, the
process policy and launcher, and `desk events`.

### Architecture

- Everything the tool can do is an **action**. Keys, menus, the action list
  and outside callers all invoke actions.
- Each action has a dotted name, typed arguments and a target, and returns a
  value. Examples: `files.enter`, `nav.down count=3`, `pane.split dir=right`.
  The `nav.*` actions are defined once and each view supplies its meaning.
- The core is pure: state plus action gives a new state plus a list of
  requested effects. A thin shell performs the effects.
- `desk` is one process: an ordinary terminal program. It opens a socket so
  that outside callers can perform actions (`desk do`), read state
  (`desk inspect`) and follow events (`desk events`). An agent runs beside it,
  in another terminal pane, and drives it through the socket.
- The effect gate: every file write, process start and network call passes
  through one policy that answers allow, deny or ask. Each caller is
  identified and has its own capabilities, so an agent can have fewer than
  the person at the keyboard.
- An agent's edit arrives as a proposal: hunks to accept or reject in the
  git view.
- Every process starts through one function that takes a policy (readable
  paths, writable paths, network) and a launcher. The first launcher runs
  the program directly. Confinement by the operating system is a separate
  layer that a later launcher can call.
- Menus are computed. Each action declares the kind of thing it applies to
  (a file, a directory, a hunk, a commit, a text selection) and a
  precondition that gives a reason when it fails. One key opens a filterable
  list of everything applicable to the thing under the cursor, both actions
  and places to go, with each action's key shown beside it.
- `desk` draws its own splits, kept minimal: enough for Miller columns and
  for an editor beside a diff. It does not depend on Rex.
- Verification goes as far as Cinch allows: refinement types, property
  tests, proofs of core invariants, and models of the action loop.
- Each tool (editor, file browser, git) is a **view** in one system of panes
  and tabs. The view abstraction stays general enough to add other view
  types later, such as a terminal.

### Keys

- Keys sit in three layers:
  1. **Workspace**: the same everywhere (focus, split, tabs, open a view).
  2. **Navigation**: the same meaning in every view (move, extend the
     selection, in and out, search, filter).
  3. **Verbs**: specific to a view (edit text, rename a file, stage a hunk).
- The kitty keyboard protocol is required. Rex supports it (it answered the
  `CSI ? u` query with `CSI ? 0 u`).
- **One rule in every view: where there is a text cursor, characters
  type; everywhere else, characters act.** A list has no text cursor, so
  `j` moves and `s` stages. A field (the filter, the commit message) and
  an open menu have one, so every character types there; a test checks
  this. Arrows, `enter`, `esc` and the `ctrl` chords work in both.
- This replaced "typing is always text, commands are chords", which was
  tried and needed a modifier for every command.
- The bindings so far:

  | Key | Action |
  |---|---|
  | `j` / `down`, `k` / `up` | Move |
  | `l` / `right` / `enter` | Open; in a field or menu, accept |
  | `h` / `left` | Go to the parent directory |
  | `g` / `home`, `G` / `end` | First row, last row |
  | `J` / `pgdown`, `K` / `pgup` | Scroll the preview or the diff |
  | `/` | Filter this list |
  | `1`, `2`, `3` (`ctrl+1`, `ctrl+2`, `ctrl+3` anywhere) | Show the files, git, the open file |
  | `.` | Show or hide hidden files |
  | `s`, `u`, `c` | Stage, unstage, commit |
  | `r` / `ctrl+r` | Reload |
  | `space` / `ctrl+space` | What can I do here? |
  | `?` / `ctrl+p` | All actions |
  | `esc` | Close the menu or field, or clear the filter; from a file, go to the files |
  | `q` / `ctrl+q` | Quit |

  The editor's chords are listed under "Status".

- The editor has one state: typing. Every command in it is a chord or a
  named key. A second state reached with `esc`, where letters acted, was
  tried and dropped: it held too few commands to be worth a mode. If the
  chords pile up, the next thing to try is a leader key that shows a
  command layer for one command.
- A chord with Command is treated as the same chord with Control
  (`cmd+s` is `ctrl+s`), so no platform is detected and nothing is
  configured. It works only for the chords the terminal passes on. Rex
  keeps many Command chords for itself; `rex/desk-keys.lua` passes them
  on to `desk` (see "Command chords through Rex" under "Open"). The bar
  still shows `^`.

### On-screen guidance

- Each pane has a frame with a title that shows the view type and its
  context, such as a path or a branch.
- One hint bar with two states, both generated from the keymap (the
  editor's, find's and the commit message's bars are still written by
  hand):
  - **Resting**: always visible. It shows the mode, the focused view's
    most-used keys, and the entry keys for the menus. It takes one line
    when everything fits and two when it does not. A refusal or failure
    is shown in it in yellow, and a confirmation ("saved a.txt",
    "committed") in green, until the next action.
  - **Expanded**: pressing a menu's entry key shows that menu at once, with
    no delay. Nested menus show a breadcrumb. `esc` or a completed action
    collapses it.
- `?` opens a searchable list of every action and its key. It is also the
  command palette.

### File browser

- Yazi-style Miller columns: parent, current, preview.
- First slice: navigate and preview only. No file operations.
- The preview shows plain text first. Syntax highlighting, directories and
  images come later.
- No git status in the browser yet.

### Cinch

- The Cinch source tree has a `cinch/terminal-ui` package (in
  `packages/terminal-ui`) with raw mode, window size, signals, key events,
  the kitty keyboard protocol, cell diffing, layout, list, tree, viewport
  and text-area widgets, and a test harness that needs no terminal. Its
  application model is state, message, update and view, which fits the pure
  core. `desk` uses it for the terminal layer, with its own event loop in
  `src/main.cinch` so that `src/desk/shell.cinch` can perform the core's
  effects.
- Bind libc through the foreign function interface only where the standard
  library and `terminal-ui` leave a gap.
- Reach git by running the `git` command and parsing its output, not by
  binding a git library.
- Ideas for using the type system, not yet tested against the compiler:
  - Actions are a sum type, so the totality checker rejects an action that a
    view does not handle.
  - Effect rows separate pure state transitions from actions that touch the
    file system or git.
  - Cursor and selection positions carry in-bounds refinements.
  - Raw mode is a linear resource that must be restored exactly once.
  - Keymap conflicts and unbound actions are compile errors.

### First milestone

The action core and the file browser: the terminal layer, the action
registry, the keymap, the hint bar, and a Miller-column browser with a
plain-text preview.

## Follow-up: Cinch's relational approach

The Cinch compiler keeps its knowledge in tables, derives more rows with
rules, and treats its outputs as rows too (see the "Introducing Cinch"
series at iankduncan.com/engineering, parts 2, 3 and 5). `desk` adopts the
same shape in stages.

Done now, as ordinary functions in `src/desk/core.cinch`:

- The state holds base facts only: the current directory, the focused
  name, the listings and file contents read so far (keyed by path), and a
  few flags.
- Everything shown is derived from those facts: the three columns, the
  preview, the cursor row, the menus and the hint bar.
- Effects are derived too. The reads to perform are the paths the screen
  needs that have not been requested.

To do when the toolchain can build this project with the self-hosted
compiler (the seed compiler has no `meta`, `machine` or `verify`):

- **Action table at compile time.** Declare `meta table Action` and
  `meta table Binding`. Rules replace the hand-written parts: a duplicate
  key becomes a compile error, the name, title and key functions are
  generated, and so is the output of `desk actions --json`.
- **Open action type.** Use `open data Action` with `extend`, so each view
  declares its own actions and the core does not list them all.
- **Architecture lint.** A rule that `desk/core` and `desk/view` never import
  an effect module.
- **The core as a machine.** Declare `machine Desk` over `step`, with
  the invariants the tests check by example today: the cursor is in
  bounds, the screen tiles the window, and a menu never runs an
  unavailable action.
- **Narrow effects.** Replace `[IO]` in the shell with capabilities such
  as `[Fs]`, `[Git]` and `[Proc]`, and swap the handlers in tests.
- **`desk explain` and `desk diff`.** Show why a fact holds (why an action is
  unavailable, why a key does what it does), and show what changed between
  two actions.
- **A query layer**, if hand-written derivations stop scaling. The git
  view, where jumps between tools are joins, is the test.

## Future features

### Replace Raycast

Use `desk` in place of Raycast for:

- **Clipboard history**: keep what was copied and paste an earlier item.
- **Window commands**: resize and tile the windows of other applications.
- **A quick launcher** for places visited regularly outside the project,
  such as opening a specific Linear ticket.
- Other Raycast commands, to be listed.

These fit the design as it stands: each is a set of actions, the launcher
is the filterable action list with more sources, and the effect gate
covers the new effects (reading the clipboard, moving windows, opening
URLs).

To work out before building:

- **A global key.** `desk` is a terminal program and only receives keys
  while its pane has focus. Raycast is summoned from anywhere. This needs
  either a small helper outside the terminal or a key bound in the
  terminal or the system that brings `desk` forward.
- **macOS interfaces.** Clipboard history needs something running all the
  time to record copies. Moving other applications' windows needs the
  Accessibility permission. Both mean libc-style bindings to macOS
  frameworks, or a helper program that `desk` talks to.
- **A process that outlives the pane.** Recording the clipboard conflicts
  with "no shared server" under "Not in scope". This feature is the first
  real reason to revisit that decision.

## Ergonomics to work on

- **What the hint bar shows.** It should not spend its space on basic
  commands such as `j/k` all the time. It should learn which commands are
  used often in each view and state, and show those. This needs a record
  of use that outlives one run of `desk`.
- **Showing the tools.** The file browser, the git view, the editor and
  later tools should be represented some other way than a word at the
  left of the bar and number keys, possibly along the top.
- **One idea to pull the tools together.** The tools feel like separate
  screens that share keys. Some unifying notion is missing: of what the
  tools are to each other, and how a person moves among them. To be
  worked out when we get to it; the two points above are probably parts
  of it.

## Open

- **Choosing an instance**: how `desk do` picks among several running
  instances. The agreed order is an explicit flag, then `DESK_INSTANCE`, then
  the one instance whose project contains the current directory.
- **Command chords through Rex**: Rex keeps many Command chords for
  itself. `rex/desk-keys.lua` binds those chords in Rex to custom actions:
  in a pane whose foreground program is `desk` the action sends the chord on to `desk`, and in
  any other pane it performs Rex's default action for the key. It lives
  in Rex's configuration (`~/.config/rex/init.lua` loads it with
  `dofile`), so `desk` gains no dependency on Rex.
  - A first version bound each key to a Lua function that called
    `rex.client.perform`. Outside `desk` the default action was not
    performed and the raw key reached the terminal, so Command+V stopped
    pasting. The app refuses actions asked for from outside it unless
    Remote Control is on in its settings, which is the likely cause.
  - The current version binds each key to a custom action. Outside `desk`
    it performs Rex's default with `rex.client.queue`; this was seen to
    work from a real keyboard for Command+F. In `desk` it types the chord
    with Control into the pane with the terminal's `write` method; this
    was seen to work from a real keyboard for Command with F, A, C and
    Shift+left. Sending the Command chord on with `pane.send_key` did
    not reach `desk`, and Rex 1.0.2 has no `input` method.
  - Command+V is not bound, because Rex's paste already reaches `desk`.
    Command with left and right are not handled: Rex's default sends a
    key to the terminal and its reference does not say which.
- **Showing `⌘` in the bar** in place of `^` on a Mac.
- **More editing commands**: by word, replace, search backwards.
- **Action keys inside a menu**: a menu's characters filter it, so an
  action's own key does not work while the menu is open. This is accepted
  for now, because the keys work outside the menu. In a field a menu
  shows the chord that works there, or no key if there is none.
- **Built-in terminal view** on libghostty: deferred. Rex is already the
  multiplexer, and an embedded emulator would not change how keys reach us.

## Not in scope

- Configuration files and user-defined keymaps.
- What a terminal multiplexer such as Rex already provides: a shared
  server, several screen clients on one workspace, shared layout and focus,
  tabs, and persistence after the program exits. The pure core keeps a
  later move behind a server possible.
- Hosting an agent in a `desk` pane, and the model loop of an agent harness.
- Enforcing confinement of programs. `desk` states the policy; another tool
  enforces it.

## License

Copyright 2026 Greg Unrein.

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE).
