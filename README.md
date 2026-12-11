![](./Editor.png)

# Visual
* Theme: Base 16 Oceanic Dark (modified)
  * Rex: install.sh applies Rex's settings and re-imports `themes/rex/Oceanic Dark Custom`
    through the running app, so Rex needs to be open with Remote Control on
    (Settings > General). Rex keeps its own copy of the theme.
* Font: Fira Code 14 in Rex: letter spacing -5%, line height +10%

# Tools
* [Rex](https://www.superlogical.com/rex) (terminal + multiplexer; config in `rex/init.lua`)
* nvim
* tig
* zsh (oh-my-zsh)
* [Rectangle](https://rectangleapp.com/)
* tmux + iTerm2, only on machines that still have them (`.tmux.conf`, `iterm/`)

# Setup

```sh
xcode-select --install                     # if not already installed
# Install Homebrew: https://brew.sh, or the .pkg from github.com/Homebrew/brew/releases
git clone https://github.com/brimtown/dotfiles ~/dotfiles   # https: no SSH key needed yet
cd ~/dotfiles && ./install.sh
```

`install.sh` can be re-run safely. It installs the `Brewfile` (and `~/.Brewfile.local`), symlinks configs
(backing up anything it replaces to `~/.dotfiles-backup/`), installs oh-my-zsh +
plugins, vim-plug + plugins, node via Volta, and registers fonts. Where they're installed,
it also sets up Rex, tmux (tmux-resurrect) and iTerm (prefs from `iterm/`). It clones my private notes repo
(`brimtown/timwiki`) to `~/timwiki` and links `~/vimwiki` to it, once SSH to GitHub
works. Anything that needs you is listed at the end.

`./doctor.sh` is a read-only health check of all of the above.

The full symlink list is in `scripts/links.sh`.

## Machine-local config (untracked)

| File | For |
|---|---|
| `~/.zshrc.local` | machine-specific shell setup, sourced from `.zshrc` |
| `~/.gitconfig.local` | machine-specific git config, included from `.gitconfig` |
| `~/.credentials` | secrets / tokens, sourced from `.zshrc` |
| `~/.zprofile` | login-shell setup (Homebrew shellenv, other tooling hooks) |
| `~/.config/rex/local.lua` | machine-specific Rex config; can return `{ session_homes = { Label = "~/dir" } }` |
| `~/.Brewfile.local` | Homebrew packages only this machine wants, installed and checked like the `Brewfile` |

Apps already installed by hand or by company MDM can be left out of `brew bundle` with
`export HOMEBREW_BUNDLE_CASK_SKIP="1password google-chrome"` in `~/.zshrc.local`.
