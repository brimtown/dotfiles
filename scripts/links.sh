# Symlinks managed by install.sh and checked by doctor.sh.
# Format: "<path in repo>|<target path>". Sourced, not executed.

DOTFILES="${DOTFILES:-$HOME/dotfiles}"

LINKS=(
  ".zshrc|$HOME/.zshrc"
  ".alias|$HOME/.alias"
  ".functions|$HOME/.functions"
  ".gitconfig|$HOME/.gitconfig"
  ".tigrc|$HOME/.tigrc"
  ".tmux.conf|$HOME/.tmux.conf"
  ".nvimrc|$HOME/.config/nvim/init.vim"
  "coc-settings.json|$HOME/.config/nvim/coc-settings.json"
  "themes/vim/colors/base16-oceanic-dark.vim|$HOME/.config/nvim/colors/base16-oceanic-dark.vim"
  "bat/config|$HOME/.config/bat/config"
  "rex/init.lua|$HOME/.config/rex/init.lua"
  ".claude/settings.json|$HOME/.claude/settings.json"
  ".claude/hooks|$HOME/.claude/hooks"
  ".claude/statusline-command.sh|$HOME/.claude/statusline-command.sh"
)

# VS Code: only linked when VS Code is installed (its User dir exists).
VSCODE_USER="$HOME/Library/Application Support/Code/User"
if [[ -d "$VSCODE_USER" ]]; then
  LINKS+=(
    "vscode/settings.json|$VSCODE_USER/settings.json"
    "vscode/keybindings.json|$VSCODE_USER/keybindings.json"
  )
fi

# Commands the configs expect to exist.
REQUIRED_COMMANDS=(brew zsh git gh nvim tmux tig eza bat rg jq trash node pyenv)

# Fonts the iTerm profile uses (PostScript names).
REQUIRED_FONTS=(FiraCodeRoman-Regular)
