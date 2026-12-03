# Uncomment below and run `zprof` to profile
# zmodload zsh/zprof

# Homebrew (usually already done by ~/.zprofile; this covers machines where it isn't)
if [[ -z "$HOMEBREW_PREFIX" && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
fi

export PATH=$HOME/bin:/usr/local/bin:$PATH
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.bun/bin:$PATH"
export HOMEBREW_NO_AUTO_UPDATE=1

# Path to your oh-my-zsh installation.
export ZSH=$HOME/.oh-my-zsh

# Set name of the theme to load. Optionally, if you set this to "random"
# it'll load a random theme each time that oh-my-zsh is loaded.
# See https://github.com/robbyrussell/oh-my-zsh/wiki/Themes
ZSH_THEME="sorin"

# Uncomment the following line to disable auto-setting terminal title.
DISABLE_AUTO_TITLE="true"

# Disable oh-my-zsh auto-update checks (run `omz update` manually)
DISABLE_AUTO_UPDATE="true"

# Explicitly set the buffer size for performance
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=10
ZSH_AUTOSUGGEST_MANUAL_REBIND="true"
# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
DISABLE_UNTRACKED_FILES_DIRTY="true"

plugins=(git gitfast zsh-autosuggestions history-substring-search zsh-syntax-highlighting wd)

source $ZSH/oh-my-zsh.sh

# The gitfast plugin overrides git_prompt_info with __git_ps1, which reads
# .git/HEAD directly (git-prompt.sh). Repos on git's reftable ref backend keep
# only a compatibility stub there reading "ref: refs/heads/.invalid", so the
# prompt shows ".invalid" instead of the branch. Re-source oh-my-zsh's git lib to reclaim its implementation,
# which asks git to resolve HEAD. Keeps gitfast's completions and async prompt.
source $ZSH/lib/git.zsh

# Keybindings
bindkey '^P' up-history
bindkey '^N' down-history
bindkey '^?' backward-delete-char
bindkey '^h' backward-delete-char
bindkey '^w' backward-kill-word
bindkey '^r' history-incremental-search-backward

# Shift + Up
bindkey '^[[1;2A' history-substring-search-up

# Shift + Down
bindkey '^[[1;2B' history-substring-search-down

precmd() { RPROMPT="" }
function zle-line-init zle-keymap-select {
   VIM_PROMPT="%{$fg_bold[yellow]%} [% NORMAL]%  %{$reset_color%}"
   RPS1="${${KEYMAP/vicmd/$VIM_PROMPT}/(main|viins)/} $EPS1"
   zle reset-prompt
}

zle -N zle-line-init
zle -N zle-keymap-select

export KEYTIMEOUT=1

# Rebind autocomplete to Shift+Tab
bindkey '^[[Z' autosuggest-execute
# ssh
# export SSH_KEY_PATH="~/.ssh/dsa_id"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
source ~/.alias
source ~/.functions
# Untracked, machine-local files (secrets, machine-specific config)
[ -f ~/.credentials ] && source ~/.credentials
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

export EDITOR=nvim
export GIT_EDITOR=$EDITOR
export VISUAL=nvim

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# Clear iTerm window title
echo "\033]; \007"

# Volta Setup (Node.js version manager)
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

if command -v pyenv 1>/dev/null 2>&1; then
  eval "$(pyenv init -)"
fi

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Commented out on purpose so dogbrew stops appending it here; machines that use
# dogbrew source it from ~/.zshrc.local instead.
# dogbrew shell-hooks: if you don't want this to be called, comment it out and dogbrew will honour that on subsequent updates.  See also the more dangerous `dogbrew self setup --disable-shell-hooks`.
# [ -f "/opt/dogbrew/share/etc/dogbrew/init.zsh" ] && . "/opt/dogbrew/share/etc/dogbrew/init.zsh"
