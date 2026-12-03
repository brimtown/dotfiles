# Dotfiles

Personal macOS dotfiles. Configs live here and are symlinked into place.

## Setting up a new Mac

1. Check prerequisites. If either is missing, ask the user to run it themselves
   (both need sudo/GUI): `xcode-select --install`, then Homebrew from https://brew.sh.
2. Run `./install.sh`. It can be re-run safely and prints a "Left for you" list at the end.
3. Run `./doctor.sh` (read-only; exit code = number of problems) and fix what fails.
4. Tell the user what's left: usually restart iTerm, `gh auth login`, an SSH key
   for GitHub, and creating `~/.credentials` / `~/.zshrc.local` contents.
5. Notes wiki: `brimtown/timwiki` is a **private** repo holding the user's vimwiki
   notes. install.sh clones it to `~/timwiki` over SSH and links `~/vimwiki` to it.
   That only works once `ssh -T git@github.com` greets `brimtown` (on a work laptop,
   the company git setup tool configures this). If it's listed as a TODO, re-run
   install.sh after SSH works. Never use anon/https clones for it, and never copy its
   contents into this public repo.

The repo has no per-machine modes. Anything machine-specific goes in the untracked
local files listed in README.md, never in tracked files.

## Layout

- `Brewfile`: packages for every machine. Keep it to things the configs here use
  or every machine wants.
- `scripts/links.sh`: the symlink list, required commands and fonts. Shared by
  `install.sh` and `doctor.sh`, so add new links there, not in either script.
- `scripts/fonts.swift`: checks/registers fonts (see gotchas).
- `iterm/com.googlecode.iterm2.plist`: iTerm prefs, loaded from this folder.
- `.claude/`: Claude Code settings, hooks and status line, symlinked into `~/.claude/`.

## Gotchas (all hit for real during setup)

- **iTerm overwrites its prefs on quit.** Don't edit the plist (or `defaults write`
  iTerm keys) while iTerm is running. Have the user quit it first, or change the
  setting in iTerm's UI. iTerm also writes back to the repo copy, so expect diffs
  in the plist after upgrades and review them before committing.
- **Font casks can install without registering.** Files in `~/Library/Fonts` were
  ignored by the font system and iTerm silently fell back to Menlo.
  `swift scripts/fonts.swift check FiraCodeRoman-Regular` verifies;
  install.sh registers them.
- **`.gitconfig` rewrites `https://github.com/` to SSH.** Public clones fail on a
  machine without an SSH key. Use `GIT_CONFIG_GLOBAL=/dev/null git clone ...`
  (install.sh does this for every clone, and for nvim's `:PlugInstall`).
- **Symlinked files get written by installers.** Tools that "add a line to your
  ~/.zshrc" (fzf, volta setup, nvm, bun, ...) edit the repo copy. Check `git diff`
  after running installers.
- **Shell aliases:** `ls` is `eza`, `rm` is `trash`, `vim` is `nvim`. In scripts use
  `command ls`, `/bin/rm`, and `/usr/bin/stat` (GNU coreutils may be first on PATH).
- **tmux exiting immediately** means `default-command` / `default-shell` points at
  something that isn't installed. `doctor.sh` tests a real session on a separate socket.
- **Volta shims:** `command -v node` can succeed with no default node installed.
  Test with `node --version` instead.
