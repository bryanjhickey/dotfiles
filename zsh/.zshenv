# XDG Base Directory Specification
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_STATE_HOME="$HOME/.local/state"

# Tell zsh to look for configs in XDG location
export ZDOTDIR="$XDG_CONFIG_HOME/zsh"

# Editor for git, crontab -e, less's v and anything else that asks. git has
# no core.editor, so this is the one place to change it. --wait makes the
# caller block until the file is closed.
export EDITOR="code --wait"
export VISUAL="$EDITOR"
