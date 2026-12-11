# Dotfiles

Personal macOS dotfiles. Configs live here and are symlinked into place.

## Setting up a new Mac

1. Check prerequisites. If either is missing, ask the user to run it themselves
   (both need sudo/GUI): `xcode-select --install`, then Homebrew from https://brew.sh.
2. Run `./install.sh`. It can be re-run safely and prints a "Left for you" list at the end.
3. Run `./doctor.sh` (read-only; exit code = number of problems) and fix what fails.
4. Tell the user what's left: usually `gh auth login`, an SSH key
   for GitHub, and creating `~/.credentials` / `~/.zshrc.local` contents.
5. Notes wiki: `brimtown/timwiki` is a **private** repo holding the user's vimwiki
   notes. install.sh clones it to `~/timwiki` over SSH and links `~/vimwiki` to it.
   That only works once `ssh -T git@github.com` greets `brimtown` (on a work laptop,
   the company git setup tool configures this). If it's listed as a TODO, re-run
   install.sh after SSH works. Never use anon/https clones for it, and never copy its
   contents into this public repo.

The repo has no per-machine modes. Anything machine-specific goes in the untracked
local files listed in README.md, never in tracked files.

Apps a machine may not have (Rex, tmux, iTerm, VS Code) are set up only where they're
installed, using checks in `scripts/links.sh`. That's how master covers both the Rex
Macs and an old Intel Mac that can't run Rex and still uses iTerm + tmux. (The
`intel-mac` branch that used to hold the tmux/iTerm parts is retired; every machine
tracks master.)

## Layout

- `Brewfile`: packages for every machine. Keep it to things the configs here use
  or every machine wants. Apps only one machine wants go in that machine's untracked
  `~/.Brewfile.local`, which install.sh and doctor.sh also use.
- `scripts/links.sh`: shared by `install.sh` and `doctor.sh`. Finds Homebrew
  (`/opt/homebrew` on Apple Silicon, `/usr/local` on Intel), sets `HAS_*` flags for
  optional apps, and lists the symlinks, required commands and fonts. Add new links
  there, not in either script.
- `scripts/fonts.swift`: checks/registers fonts (see gotchas).
- `rex/init.lua`: Rex keybindings (ex-tmux prefix, vim-aware pane focus, cmd+t Claude tab).
- `.tmux.conf`, `iterm/com.googlecode.iterm2.plist`: tmux config and iTerm prefs (iTerm
  loads them from this folder), set up only where tmux / iTerm are installed. tmux has
  no Claude Code hooks anymore; they cluttered Claude's settings.
- `.claude/`: Claude Code settings and status line, symlinked into `~/.claude/`.

## Gotchas (all hit for real during setup)

- **iTerm overwrites its prefs on quit.** Don't edit the plist (or `defaults write`
  iTerm keys) while iTerm is running. Have the user quit it first, or change the
  setting in iTerm's UI. iTerm also writes back to the repo copy, so expect diffs
  in the plist after upgrades and review them before committing.
- **Font casks can install without registering.** Files in `~/Library/Fonts` were
  ignored by the font system and the terminal silently fell back to Menlo.
  `swift scripts/fonts.swift check FiraCodeRoman-Regular` verifies;
  install.sh registers them.
- **`.gitconfig` rewrites `https://github.com/` to SSH.** Public clones fail on a
  machine without an SSH key. Use `GIT_CONFIG_GLOBAL=/dev/null git clone ...`
  (install.sh does this for every clone, and for nvim's `:PlugInstall`).
- **Symlinked files get written by installers.** Tools that "add a line to your
  ~/.zshrc" (fzf, volta setup, nvm, bun, ...) edit the repo copy. Check `git diff`
  after running installers.
- **Shell aliases:** interactively `ls` is `eza`, `rm` is `trash`, `vim` is `nvim`.
  The `rm`/`ls` aliases are skipped when `$CLAUDECODE` is set, since Claude Code
  snapshots aliases into its own shell. In scripts use `command ls`, `/bin/rm`.
- **Casks for apps installed by hand or by company MDM** (Rex, 1Password, Chrome) fail
  `brew bundle` with "already an App". List them in `HOMEBREW_BUNDLE_CASK_SKIP` in
  `~/.zshrc.local`: brew bundle skips them, and install.sh/doctor.sh ignore them.
  install.sh keeps going (with a TODO) if `brew bundle` fails anyway. The other fix is
  `brew install --cask --adopt <cask>` (needs sudo), but not for MDM-managed apps.
- **sudo from Claude / `!` commands** has no TTY, so password prompts fail. Enable
  Touch ID for sudo (`/etc/pam.d/sudo_local`, from Apple's `.template`). Writing that
  file from Rex fails with "Operation not permitted" (TCC): do it once in Terminal.app.
- **Rex bindings silently missing** means init.lua isn't loaded: Rex reads it only at
  startup or on `client.config.reload` (install.sh reloads it). Check with
  `rex actions | grep claude_tab` (init.lua actions are server actions, not client ones).
- **`rex do` fails with "client target default is ambiguous"** when the Rex server lists
  more than one app client: two copies of Rex open, or copies that quit but are still
  listed, or the Rex app on another device (an iPhone over Tailscale, which has no
  pid). Pass `-C <client_id>` from `rex client list --json` (the newest one with a pid
  that is running); install.sh does this. A `rex do` that only prints a client list hit this.
- **Set Rex settings live, not with `defaults write`.** `rex -C <client> do
  client.setting.<name> value=...` applies at once and Rex saves it; a running Rex
  ignores (and may overwrite) `defaults write`. Values match the Settings UI: opacity is
  a percent (85, not 0.85). Rex doesn't save some defaults (font style Regular), so a
  missing plist key doesn't mean the setting is off.
- **Cask adopt/upgrade from Rex** fails with `chgrp ... Operation not permitted` until
  Rex has System Settings > Privacy & Security > App Management (then restart Rex).
- **tmux exiting immediately** means `default-command` / `default-shell` points at
  something that isn't installed. `doctor.sh` tests a real session on a separate socket.
- **Volta shims:** `command -v node` can succeed with no default node installed.
  Test with `node --version` instead.
