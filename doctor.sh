#!/bin/bash
# Read-only health check for the dotfiles setup. Changes nothing.
# Exit code is the number of problems found (0 = healthy).
set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DOTFILES
# shellcheck source=scripts/links.sh
source "$DOTFILES/scripts/links.sh"

[[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv bash)"
export PATH="$HOME/.volta/bin:$HOME/.local/bin:$HOME/.pyenv/shims:$PATH"

problems=0
ok()  { printf '  \033[32mok\033[0m    %s\n' "$*"; }
bad() { printf '  \033[31mFAIL\033[0m  %s\n' "$*"; problems=$((problems + 1)); }
section() { printf '\n%s\n' "$*"; }

section "Symlinks"
for entry in "${LINKS[@]}"; do
  src="$DOTFILES/${entry%%|*}"
  dest="${entry#*|}"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then ok "$dest"
  elif [[ -e "$dest" ]]; then bad "$dest exists but isn't a link to $src"
  else bad "$dest missing"
  fi
done

section "Commands"
for cmd in "${REQUIRED_COMMANDS[@]}"; do
  command -v "$cmd" >/dev/null 2>&1 && ok "$cmd" || bad "$cmd not found"
done

section "Homebrew"
if brew bundle check --file="$DOTFILES/Brewfile" >/dev/null 2>&1; then ok "Brewfile satisfied"
else bad "Brewfile not satisfied (run: brew bundle --file=$DOTFILES/Brewfile)"
fi

section "Plugins"
for d in "$HOME/.oh-my-zsh" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-history-substring-search" \
         "$HOME/.config/tmux/tmux-resurrect" \
         "$HOME/.local/share/nvim/site/autoload/plug.vim"; do
  [[ -e "$d" ]] && ok "$d" || bad "$d missing"
done

section "Notes wiki"
if [[ -d "$HOME/timwiki/.git" && -L "$HOME/vimwiki" && "$(readlink "$HOME/vimwiki")" == "$HOME/timwiki" ]]; then
  ok "~/vimwiki -> ~/timwiki"
elif [[ -d "$HOME/timwiki/.git" ]]; then
  bad "~/timwiki is cloned but ~/vimwiki doesn't link to it"
else
  bad "~/timwiki missing (private repo brimtown/timwiki; install.sh clones it once GitHub SSH works)"
fi

section "Fonts"
for f in "${REQUIRED_FONTS[@]}"; do
  swift "$DOTFILES/scripts/fonts.swift" check "$f" >/dev/null 2>&1 \
    && ok "$f" || bad "$f doesn't load (run install.sh to register fonts)"
done

section "tmux"
# Separate socket so this never touches a real tmux server.
sock="doctor-$$"
if tmux -L "$sock" -f "$HOME/.tmux.conf" new-session -d -s doctor 2>/dev/null \
   && sleep 1 && tmux -L "$sock" has-session -t doctor 2>/dev/null; then
  ok "session starts and stays up"
else
  bad "tmux session exits right away (check default-command / default-shell in .tmux.conf)"
fi
tmux -L "$sock" kill-server 2>/dev/null
rm -f "${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)/$sock"  # kill-server leaves the socket file

section "iTerm2"
folder="$(defaults read com.googlecode.iterm2 PrefsCustomFolder 2>/dev/null || true)"
load="$(defaults read com.googlecode.iterm2 LoadPrefsFromCustomFolder 2>/dev/null || true)"
if [[ "$folder" == "$DOTFILES/iterm" && "$load" == "1" ]]; then ok "loads prefs from $folder"
else bad "iTerm isn't loading prefs from $DOTFILES/iterm"
fi

echo
if ((problems)); then echo "$problems problem(s) found."; else echo "All good."; fi
exit "$problems"
