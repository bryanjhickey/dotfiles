alias reload-zsh="source $ZDOTDIR/.zshrc"
alias edit-zsh="code $ZDOTDIR/.zshrc"
alias claudey='claude --dangerously-skip-permissions'
alias cl="claude"

# Don't let brew upgrade casks that update themselves (e.g. Bitwarden)
export HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1

# Daily Homebrew maintenance runs from the dotfiles.brew-maintenance LaunchAgent.

# history setup (XDG state dir, alongside the other XDG paths)
mkdir -p "$XDG_STATE_HOME/zsh"
HISTFILE="$XDG_STATE_HOME/zsh/history"
SAVEHIST=50000
HISTSIZE=50000
setopt share_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify

# completion using arrow keys (based on history)
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward

source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ---- FZF -----

# Completion system (needed for Tab completion of git, brew, gh, … and fzf's **)
mkdir -p "$XDG_CACHE_HOME/zsh"
autoload -Uz compinit && compinit -d "$XDG_CACHE_HOME/zsh/zcompdump"

# Set up fzf key bindings and fuzzy completion
eval "$(fzf --zsh)"

# --- setup fzf theme ---
fg="#CBE0F0"
purple="#B388FF"
blue="#06BCE4"
cyan="#2CF9ED"

export FZF_DEFAULT_OPTS="--color=fg:${fg},hl:${purple},fg+:${fg},hl+:${purple},info:${blue},prompt:${cyan},pointer:${cyan},marker:${cyan},spinner:${cyan},header:${cyan}"

# -- Use fd instead of fzf --

export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"

# Use fd (https://github.com/sharkdp/fd) for listing path candidates.
# - The first argument to the function ($1) is the base path to start traversal
# - See the source code (completion.{bash,zsh}) for the details.
_fzf_compgen_path() {
  fd --hidden --exclude .git . "$1"
}

# Use fd to generate the list for directory completion
_fzf_compgen_dir() {
  fd --type=d --hidden --exclude .git . "$1"
}

source "$XDG_CONFIG_HOME/fzf/fzf-git.sh/fzf-git.sh"

show_file_or_dir_preview="if [ -d {} ]; then eza --tree --color=always {} | head -200; else bat -n --color=always --line-range :500 {}; fi"

export FZF_CTRL_T_OPTS="--preview '$show_file_or_dir_preview'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

# Advanced customization of fzf options via _fzf_comprun function
# - The first argument to the function is the name of the command.
# - You should make sure to pass the rest of the arguments to fzf.
_fzf_comprun() {
  local command=$1
  shift

  case "$command" in
    cd)           fzf --preview 'eza --tree --color=always {} | head -200' "$@" ;;
    export|unset) fzf --preview "eval 'echo \${}'"         "$@" ;;
    ssh)          fzf --preview 'dig {}'                   "$@" ;;
    *)            fzf --preview "$show_file_or_dir_preview" "$@" ;;
  esac
}

# ----- Bat (better cat) -----

export BAT_THEME=tokyonight_night

# ---- Eza (better ls) -----

alias ls="eza --icons=always"

# ---- TheFuck -----

eval $(thefuck --alias fk)

# ---- Zoxide (better cd) ----
if [[ $- == *i* ]]; then
  eval "$(zoxide init zsh)"
  alias cd="z"
else
  # Non-interactive fallback (e.g. Claude Code)
  function z() { builtin cd "$(zoxide query -- "$@")" ; }
  alias cd="z"
fi

alias pn="pnpm"

# Git aliases
alias ga="git add ."
alias gcm="git commit -m"

export PATH="$HOME/.local/bin:$PATH"

# libpq is keg-only; this puts psql, pg_dump and friends on PATH
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"

# direnv
eval "$(direnv hook zsh)"

# ---- Starship prompt ----
eval "$(starship init zsh)"

# ---- Quick-capture commands (note, obs, daily) ----
source "$ZDOTDIR/notes.zsh"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end
