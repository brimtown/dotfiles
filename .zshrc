# Uncomment below and run `zprof` to profile
# zmodload zsh/zprof

# Homebrew (usually already done by ~/.zprofile; this covers machines where it isn't).
# /opt/homebrew on Apple Silicon, /usr/local on Intel.
if [[ -z "$HOMEBREW_PREFIX" ]]; then
  for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $_brew ]]; then eval "$($_brew shellenv zsh)"; break; fi
  done
  unset _brew
fi

export PATH="$HOME/.local/bin:$PATH"
export HOMEBREW_NO_AUTO_UPDATE=1

# oh-my-zsh
export ZSH=$HOME/.oh-my-zsh
ZSH_THEME="sorin"
DISABLE_AUTO_UPDATE="true"      # run `omz update` manually
DISABLE_UNTRACKED_FILES_DIRTY="true"
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=10
ZSH_AUTOSUGGEST_MANUAL_REBIND="true"

plugins=(git gitfast zsh-autosuggestions history-substring-search zsh-syntax-highlighting wd)

source $ZSH/oh-my-zsh.sh

# Tab titles: the current directory at a prompt, the command while one runs.
# Set after oh-my-zsh, which resets these when it loads. (tmux ignores them:
# allow-rename is off in .tmux.conf.)
ZSH_THEME_TERM_TAB_TITLE_IDLE="%~"
ZSH_THEME_TERM_TITLE_IDLE="%~"

# The gitfast plugin overrides git_prompt_info with __git_ps1, which reads
# .git/HEAD directly (git-prompt.sh). Repos on git's reftable ref backend keep
# only a compatibility stub there reading "ref: refs/heads/.invalid", so the
# prompt shows ".invalid" instead of the branch. Re-source oh-my-zsh's git lib to reclaim its implementation,
# which asks git to resolve HEAD. Keeps gitfast's completions and async prompt.
source $ZSH/lib/git.zsh

# Keybindings
bindkey '^[[1;2A' history-substring-search-up    # Shift + Up
bindkey '^[[1;2B' history-substring-search-down  # Shift + Down
bindkey '^[[Z' autosuggest-execute               # Shift + Tab

source ~/.alias
# Claude Code runs its commands in this shell. Make zsh closer to bash there:
# unmatched globs (*.js, url?x=1, pkg[extra]) pass through instead of erroring.
[[ -n "$CLAUDECODE" ]] && setopt NO_NOMATCH
# Untracked, machine-local files (secrets, machine-specific config)
[ -f ~/.credentials ] && source ~/.credentials
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

export EDITOR=nvim
export GIT_EDITOR=$EDITOR
export VISUAL=nvim

# iTerm shell integration, on machines where it was installed (iTerm2 > Install Shell Integration)
[ -f ~/.iterm2_shell_integration.zsh ] && source ~/.iterm2_shell_integration.zsh

# Written by fzf's installer (run by vim-plug); kept so it doesn't re-append itself here.
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# Volta (Node.js version manager)
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

# Commented out on purpose so dogbrew stops appending it here; machines that use
# dogbrew source it from ~/.zshrc.local instead.
# dogbrew shell-hooks: if you don't want this to be called, comment it out and dogbrew will honour that on subsequent updates.  See also the more dangerous `dogbrew self setup --disable-shell-hooks`.
# [ -f "/opt/dogbrew/share/etc/dogbrew/init.zsh" ] && . "/opt/dogbrew/share/etc/dogbrew/init.zsh"
