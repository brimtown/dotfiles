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
missing="$(brewfile_missing)"
if [[ -z "$missing" ]]; then ok "Brewfile satisfied${HOMEBREW_BUNDLE_CASK_SKIP:+ (skipping casks: $HOMEBREW_BUNDLE_CASK_SKIP)}"
else bad "Brewfile not satisfied: ${missing//$'\n'/, } (run install.sh)"
fi

section "Plugins"
for d in "$HOME/.oh-my-zsh" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting" \
         "$HOME/.oh-my-zsh/custom/plugins/zsh-history-substring-search" \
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

echo
if ((problems)); then echo "$problems problem(s) found."; else echo "All good."; fi
exit "$problems"
