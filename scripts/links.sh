# Shared by install.sh and doctor.sh: finds Homebrew, which optional apps are installed,
# and lists the symlinks, required commands and fonts. Sourced, not executed.

DOTFILES="${DOTFILES:-$HOME/dotfiles}"

# Homebrew: /opt/homebrew on Apple Silicon, /usr/local on Intel.
BREW=""
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  if [[ -x "$b" ]]; then BREW="$b"; break; fi
done
if [[ -n "$BREW" ]]; then eval "$("$BREW" shellenv bash)"; fi

# Rex: its setup steps and checks only run where it's installed. Its CLI is only on
# PATH inside Rex, so add it here too (for running these scripts from Terminal.app).
HAS_REX=0
if [[ -d /Applications/Rex.app ]]; then HAS_REX=1; fi
REX_CLI_DIR="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
if [[ -d "$REX_CLI_DIR" ]]; then PATH="$PATH:$REX_CLI_DIR"; fi
# tmux and iTerm: Rex replaced both, but machines that still have them (like the Intel
# Mac, which can't run Rex) keep their config. Only set up where they're installed.
HAS_TMUX=0
if command -v tmux >/dev/null 2>&1; then HAS_TMUX=1; fi
HAS_ITERM=0
if [[ -d /Applications/iTerm.app ]]; then HAS_ITERM=1; fi
# Rex can't run on Intel Macs, so brew bundle shouldn't try to install it there.
if [[ "$(uname -m)" == x86_64 ]]; then
  export HOMEBREW_BUNDLE_CASK_SKIP="${HOMEBREW_BUNDLE_CASK_SKIP:+$HOMEBREW_BUNDLE_CASK_SKIP }rex-app"
fi

# Symlinks. Format: "<path in repo>|<target path>".
LINKS=(
  ".zshrc|$HOME/.zshrc"
  ".alias|$HOME/.alias"
  ".gitconfig|$HOME/.gitconfig"
  ".tigrc|$HOME/.tigrc"
  ".nvimrc|$HOME/.config/nvim/init.vim"
  "coc-settings.json|$HOME/.config/nvim/coc-settings.json"
  "themes/vim/colors/base16-oceanic-dark.vim|$HOME/.config/nvim/colors/base16-oceanic-dark.vim"
  "bat/config|$HOME/.config/bat/config"
  "rex/init.lua|$HOME/.config/rex/init.lua"
  ".claude/settings.json|$HOME/.claude/settings.json"
  ".claude/statusline-command.sh|$HOME/.claude/statusline-command.sh"
  ".claude/themes|$HOME/.claude/themes"
)

# VS Code: only linked when VS Code is installed (its User dir exists).
VSCODE_USER="$HOME/Library/Application Support/Code/User"
if [[ -d "$VSCODE_USER" ]]; then
  LINKS+=(
    "vscode/settings.json|$VSCODE_USER/settings.json"
    "vscode/keybindings.json|$VSCODE_USER/keybindings.json"
  )
fi
if ((HAS_TMUX)); then LINKS+=(".tmux.conf|$HOME/.tmux.conf"); fi

# Commands the configs expect to exist.
REQUIRED_COMMANDS=(brew zsh git gh nvim tig eza bat rg jq trash node uv)
if ((HAS_REX)); then REQUIRED_COMMANDS+=(rex); fi

# Fonts the Rex theme and nvim expect (PostScript names).
REQUIRED_FONTS=(FiraCodeRoman-Regular)

# Brewfiles: the shared one, plus this machine's own apps in ~/.Brewfile.local (untracked).
BREWFILES=("$DOTFILES/Brewfile")
if [[ -f "$HOME/.Brewfile.local" ]]; then BREWFILES+=("$HOME/.Brewfile.local"); fi
# A Brewfile's name for messages: Brewfile, ~/.Brewfile.local.
brewfile_name() {
  local f="${1#"$DOTFILES"/}"
  if [[ "$f" == "$HOME"/* ]]; then echo "~${f#"$HOME"}"; else echo "$f"; fi
}

# Entries of Brewfile $1 that `brew bundle check` reports missing, minus casks/formulae listed in
# HOMEBREW_BUNDLE_CASK_SKIP / HOMEBREW_BUNDLE_BREW_SKIP (set those in ~/.zshrc.local for
# apps installed by hand or by company MDM). `brew bundle install` honors the skip lists,
# but `brew bundle check` doesn't. Prints "<Type> <name>" per line; nothing = all good.
brewfile_missing() {
  local out kind name skip=" ${HOMEBREW_BUNDLE_CASK_SKIP:-} ${HOMEBREW_BUNDLE_BREW_SKIP:-} "
  out="$(brew bundle check --verbose --file="$1" 2>&1)" && return 0
  if ! grep -q 'needs to be' <<<"$out"; then echo "(brew bundle check failed)"; return 0; fi
  sed -nE 's/^[^A-Za-z]*([A-Z][a-z]+) ([^ ]+) needs to be .*/\1 \2/p' <<<"$out" |
    while read -r kind name; do
      if [[ "$skip" != *" $name "* ]]; then echo "$kind $name"; fi
    done
}
