#!/bin/bash
# Set up this Mac from the dotfiles repo. Safe to re-run: every step skips
# work that's already done. Run ./doctor.sh afterwards (this script does too).
#
# Steps that need a human (sudo / GUI) are reported and skipped, never forced:
#   - Xcode Command Line Tools, Homebrew itself
#   - iTerm prefs folder, if iTerm is running (iTerm overwrites prefs on quit)
#   - Rectangle prefs, if it's running (same reason)
#   - Rex settings and theme, if Rex isn't open (they're applied live through the app)
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DOTFILES
# shellcheck source=scripts/links.sh
source "$DOTFILES/scripts/links.sh"

BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
TODO=()

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
todo() { TODO+=("$*"); printf '    \033[1;33mTODO:\033[0m %s\n' "$*"; }

# .gitconfig rewrites https://github.com/ to SSH. On a new machine without an
# SSH key that breaks every public clone, so clone with no global git config.
anon_git() { GIT_CONFIG_GLOBAL=/dev/null git "$@"; }

clone_if_missing() { # <url> <dir>
  if [[ -d "$2/.git" ]]; then note "ok: $2"; else anon_git clone --depth 1 "$1" "$2"; fi
}

# --- Preflight ---------------------------------------------------------------
step "Preflight"
[[ "$(uname)" == "Darwin" ]] || { echo "macOS only"; exit 1; }

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode Command Line Tools missing. Run:  xcode-select --install   then re-run."
  exit 1
fi

if [[ -z "$BREW" ]]; then  # found (and shellenv loaded) by scripts/links.sh
  echo "Homebrew missing. It needs sudo, so run it yourself:"
  echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
  echo "then re-run ./install.sh"
  exit 1
fi
note "ok"

# --- Homebrew packages -------------------------------------------------------
for brewfile in "${BREWFILES[@]}"; do
  step "Homebrew packages ($(brewfile_name "$brewfile"))"
  missing="$(brewfile_missing "$brewfile")"
  if [[ -z "$missing" ]]; then
    note "ok: all installed${HOMEBREW_BUNDLE_CASK_SKIP:+ (skipping casks: $HOMEBREW_BUNDLE_CASK_SKIP)}"
  elif ! brew bundle install --file="$brewfile"; then
    # Usually a cask for an app that's already in /Applications ("already an App").
    # Report it and keep going; nothing else here depends on it.
    todo "brew bundle failed for $(brewfile_name "$brewfile") (see above). For apps installed by hand or by company MDM, add their casks to HOMEBREW_BUNDLE_CASK_SKIP in ~/.zshrc.local, open a new terminal and re-run"
  fi
done

# --- Symlinks ----------------------------------------------------------------
step "Symlinks"
for entry in "${LINKS[@]}"; do
  src="$DOTFILES/${entry%%|*}"
  dest="${entry#*|}"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    note "ok: $dest"
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" || -L "$dest" ]]; then
    mkdir -p "$BACKUP_DIR"
    mv "$dest" "$BACKUP_DIR/"
    note "backed up existing $dest -> $BACKUP_DIR/"
  fi
  ln -s "$src" "$dest"
  note "linked: $dest"
done

# --- Machine-local files (untracked) -----------------------------------------
step "Machine-local files"
if [[ ! -e "$HOME/.gitconfig.local" ]]; then
  printf '# Machine-local git config (untracked). Included from ~/dotfiles/.gitconfig.\n' > "$HOME/.gitconfig.local"
  note "created ~/.gitconfig.local"
else
  note "ok: ~/.gitconfig.local"
fi
if [[ ! -e "$HOME/.zshrc.local" ]]; then
  printf '# Machine-local zsh config (untracked). Sourced from ~/dotfiles/.zshrc.\n' > "$HOME/.zshrc.local"
  note "created ~/.zshrc.local"
else
  note "ok: ~/.zshrc.local"
fi

# --- oh-my-zsh + plugins -----------------------------------------------------
step "oh-my-zsh"
if [[ -d "$HOME/.oh-my-zsh" ]]; then
  note "ok: ~/.oh-my-zsh"
else
  # Plain clone instead of the omz installer, which would replace our .zshrc.
  anon_git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
clone_if_missing https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_if_missing https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_if_missing https://github.com/zsh-users/zsh-history-substring-search "$ZSH_CUSTOM/plugins/zsh-history-substring-search"

# --- tmux (only where it's installed) -------------------------------------------
if ((HAS_TMUX)); then
  step "tmux plugins"
  clone_if_missing https://github.com/tmux-plugins/tmux-resurrect "$HOME/.config/tmux/tmux-resurrect"
fi

# --- Node (Volta) ------------------------------------------------------------
step "Node via Volta (needed by coc.nvim and copilot.vim)"
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"
if node --version >/dev/null 2>&1; then  # a bare volta shim with no default node fails here
  note "ok: node $(node --version)"
else
  volta install node@lts
fi

# --- Neovim ------------------------------------------------------------------
step "Neovim plugins (vim-plug)"
PLUG="$HOME/.local/share/nvim/site/autoload/plug.vim"
if [[ ! -f "$PLUG" ]]; then
  curl -fsSLo "$PLUG" --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
fi
# vim-plug clones over https too, so the same SSH rewrite applies.
GIT_CONFIG_GLOBAL=/dev/null nvim --headless +PlugInstall +qall >/dev/null 2>&1 \
  && note "ok" || todo "nvim +PlugInstall failed; open nvim and run :PlugInstall to see why"

# --- Notes wiki (private repo) -------------------------------------------------
step "Notes wiki (brimtown/timwiki, private)"
# vimwiki reads ~/vimwiki (see .nvimrc), which links to the timwiki clone. The repo
# is private, so this clones over SSH and needs GitHub SSH auth as brimtown. If that
# isn't set up yet, it's left as a TODO instead of failing the run.
if [[ -d "$HOME/timwiki/.git" ]]; then
  note "ok: ~/timwiki"
elif GIT_SSH_COMMAND="ssh -o BatchMode=yes" git clone -q git@github.com:brimtown/timwiki.git "$HOME/timwiki" 2>/dev/null; then
  note "cloned: ~/timwiki"
else
  todo "clone the private notes repo once SSH to GitHub works as brimtown (check: ssh -T git@github.com):  git clone git@github.com:brimtown/timwiki.git ~/timwiki   then re-run"
fi
if [[ -d "$HOME/timwiki" && ! -e "$HOME/vimwiki" ]]; then
  ln -s "$HOME/timwiki" "$HOME/vimwiki"
  note "linked: ~/vimwiki -> ~/timwiki"
fi

# --- Fonts -------------------------------------------------------------------
step "Fonts"
if swift "$DOTFILES/scripts/fonts.swift" check "${REQUIRED_FONTS[@]}" >/dev/null 2>&1; then
  note "ok"
else
  shopt -s nullglob
  fonts=("$HOME"/Library/Fonts/FiraCode-*.ttf)
  shopt -u nullglob
  if ((${#fonts[@]})); then
    swift "$DOTFILES/scripts/fonts.swift" register "${fonts[@]}"
    note "registered ${#fonts[@]} FiraCode files"
  else
    todo "FiraCode files not found in ~/Library/Fonts (is the font-fira-code cask installed?)"
  fi
fi

# --- iTerm2 (only where it's installed) -----------------------------------------
if ((HAS_ITERM)); then
  step "iTerm2 prefs folder"
  current="$(defaults read com.googlecode.iterm2 PrefsCustomFolder 2>/dev/null || true)"
  if [[ "$current" == "$DOTFILES/iterm" ]]; then
    note "ok: loading prefs from $DOTFILES/iterm"
  elif pgrep -xq iTerm2; then
    todo "iTerm is running, so prefs weren't changed. Quit iTerm (Cmd-Q) and re-run, or set Settings > General > Settings > 'Load settings from a custom folder' to $DOTFILES/iterm"
  else
    defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$DOTFILES/iterm"
    defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
    note "set: iTerm will load prefs from $DOTFILES/iterm on next launch"
  fi
fi

# --- macOS + app prefs (not file-based, so set with defaults) ----------------
step "macOS prefs"
defaults write -g KeyRepeat -int 2          # fastest key repeat
defaults write -g InitialKeyRepeat -int 15  # shortest delay before repeat
if [[ "$(defaults read com.apple.dock autohide 2>/dev/null)" != "1" ]]; then
  defaults write com.apple.dock autohide -bool true && killall Dock
  note "set: Dock auto-hides"
fi
# Rectangle: cmd+opt + f / arrows. Key codes: f=3, left=123, right=124, down=125,
# up=126. Modifiers: cmd (1<<20) + opt (1<<19).
# Rectangle rewrites its prefs on quit, so only change them while it's not running.
RECT_MODS=1572864
RECT_KEYS=(maximize:3 leftHalf:123 rightHalf:124 bottomHalf:125 topHalf:126)
rect_ok=1
for k in "${RECT_KEYS[@]}"; do
  [[ "$(defaults read com.knollsoft.Rectangle "${k%%:*}" 2>/dev/null | tr -d ' \n')" == "{keyCode=${k#*:};modifierFlags=$RECT_MODS;}" ]] || rect_ok=0
done
if ((rect_ok)); then
  note "ok: Rectangle shortcuts"
elif pgrep -xq Rectangle; then
  todo "Rectangle is running, so its cmd+opt shortcuts weren't set. Quit it and re-run"
else
  for k in "${RECT_KEYS[@]}"; do
    defaults write com.knollsoft.Rectangle "${k%%:*}" -dict keyCode -int "${k#*:}" modifierFlags -int "$RECT_MODS"
  done
  note "set: Rectangle cmd+opt + f/arrows"
fi
# --- Rex (only where it's installed) -------------------------------------------
step "Rex"
# Everything here goes through the running app (`rex do`), which applies it at once and
# saves it itself; no quitting Rex. Needs Settings > General > Remote Control on.
# The newest running Rex app client. The server can keep listing app clients that have
# quit, and then a bare `rex do` fails as ambiguous, so always pass -C.
rex_client() {
  local id pid list
  list="$(rex --autostart=false client list --json 2>/dev/null |
    jq -r '[.clients[] | select(.info.kind == "app" and (.principal.pid // 0) > 0)]
           | sort_by(.connected_at) | reverse | .[] | "\(.client_id) \(.principal.pid)"' 2>/dev/null)" || return 0
  # Apps on other devices (an iPhone over Tailscale) have no pid here; skip them,
  # since `kill -0 0` would succeed for any process group.
  while read -r id pid; do
    if [[ -n "$id" ]] && ((pid > 0)) && kill -0 "$pid" 2>/dev/null; then echo "$id"; return 0; fi
  done <<<"$list"
}
REX_CLIENT=""
if ((HAS_REX)) && pgrep -xq Rex; then REX_CLIENT="$(rex_client)"; fi
if ((!HAS_REX)); then
  note "skipped: Rex isn't installed"
elif [[ -z "$REX_CLIENT" ]]; then
  todo "open Rex (with Settings > General > Remote Control on) and re-run, to apply its settings and theme"
else
  rexdo() { rex --autostart=false -C "$REX_CLIENT" do "$@" >/dev/null 2>&1; }
  # Fira Code 14 tightened (-5% letter spacing) with 10% extra line height, sidebar on the
  # left, compact panes, copy on select, no animations, inactive panes dimmed to 85%.
  # "<name under client.setting.>|<value>"; list them with `rex -C <client> actions`.
  # Values are what Settings shows: opacity is a percent, not a fraction.
  REX_SETTINGS=(
    "terminal.typography.font|Fira Code"
    "terminal.typography.size|14"
    "terminal.typography.style|Regular"
    "terminal.typography.line_height|10"             # percent of extra space between lines
    "terminal.advanced_fonts.character_spacing|-5.0%"
    "terminal.advanced_fonts.ligatures|true"
    "terminal.selection.copy_on_select|true"
    "interface.toolbar.layout|left"                  # sidebar on the left, vertical tabs
    "interface.panes.density|compact"
    "interface.animation.style|off"
    "interface.inactive_panes.content_opacity|85"    # dim panes you're not in
    "interface.inactive_panes.surface_opacity|85"
    "interface.active_panes.active_border|false"
    "interface.pane_padding.program_background|true"
  )
  rejected=()
  for s in "${REX_SETTINGS[@]}"; do
    rexdo "client.setting.${s%%|*}" value="${s#*|}" || rejected+=("${s%%|*}")
  done
  if ((${#rejected[@]})); then
    todo "Rex rejected these settings (renamed?): ${rejected[*]}. Check with: rex -C $REX_CLIENT actions"
  else
    note "set: Rex settings (${#REX_SETTINGS[@]})"
  fi
  # Rex reads ~/.config/rex/init.lua only at startup or on reload, so a Rex that was already
  # open when the link was made (or init.lua changed) runs the old bindings until reloaded.
  if rexdo client.config.reload; then note "reloaded Rex config"; fi
  # Theme: stored as an opaque blob in Rex's prefs, so import the file through the app.
  # Re-importing updates the existing theme in place, so edits to the file apply on re-run.
  REX_THEME="Oceanic Dark Custom"
  if rexdo client.theme.import path="$DOTFILES/themes/rex/$REX_THEME" &&
     rexdo client.setting.themes.dark.palette value="$REX_THEME" &&
     rexdo client.setting.interface.appearance.scheme value=dark; then
    note "set: Rex theme $REX_THEME (dark)"
  else
    todo "Rex theme import failed. Try: rex -C $REX_CLIENT do client.theme.import path=\"$DOTFILES/themes/rex/$REX_THEME\""
  fi
fi

# --- Claude Code -------------------------------------------------------------
step "Claude Code"
if command -v claude >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/claude" ]]; then
  note "ok"
else
  todo "install Claude Code:  curl -fsSL https://claude.ai/install.sh | bash"
fi

# --- Done --------------------------------------------------------------------
step "Health check"
"$DOTFILES/doctor.sh" || true

if ((${#TODO[@]})); then
  step "Left for you"
  for t in "${TODO[@]}"; do note "- $t"; done
fi
[[ -d "$BACKUP_DIR" ]] && note "Replaced files were backed up to $BACKUP_DIR"
echo
echo "Open a new terminal to pick everything up."
