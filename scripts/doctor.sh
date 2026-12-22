#!/usr/bin/env bash
# Report drift between this repo and the machine. Changes nothing; run
# ./install.sh (or the command it suggests) to fix what it finds.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

problems=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
bad() { printf '  \033[31m✗\033[0m %s\n' "$1"; problems=$((problems + 1)); }
detail() { sed 's/^/      /'; }

echo "Profile"
# Saved by install.sh (scripts/profile.sh); picks the Brewfile layer.
profile_file=${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env
profile='' COMPUTER_NAME=''
if [[ -r $profile_file ]]; then
  # shellcheck source=/dev/null
  source "$profile_file"
  profile=${DOTFILES_PROFILE:-}
fi
brewfiles=(Brewfile)
if [[ -z $profile ]]; then
  bad "no profile saved in ${profile_file/#$HOME/\~} (re-run ./install.sh)"
elif [[ ! -f Brewfile.$profile ]]; then
  bad "profile '$profile' has no Brewfile.$profile (edit ${profile_file/#$HOME/\~})"
else
  ok "$profile"
  brewfiles+=("Brewfile.$profile")
fi
# macOS can rename a Mac (a -2 suffix after a network clash, or by hand in
# System Settings), so compare against the saved name.
if [[ -z $COMPUTER_NAME ]]; then
  bad "no computer name saved (re-run ./install.sh)"
elif [[ $(scutil --get ComputerName) != "$COMPUTER_NAME" ]]; then
  bad "computer name is '$(scutil --get ComputerName)', saved as '$COMPUTER_NAME' (re-run ./install.sh)"
else
  ok "named $COMPUTER_NAME"
fi

echo "Homebrew"
for brewfile in "${brewfiles[@]}"; do
  if out=$(brew bundle check --file="$brewfile" --verbose 2>&1); then
    ok "$brewfile satisfied"
  else
    bad "$brewfile has missing items (brew bundle install --file=$brewfile)"
    grep -E 'needs to be installed' <<<"$out" | detail
  fi
done
# brew bundle check trusts Homebrew's records, so a cask whose app was deleted
# by hand still passes. Look for each cask's app (casks that install a pkg or
# a binary have no app entry and are skipped).
missing_apps=$(
  brew info --cask --json=v2 --installed 2>/dev/null \
    | jq -r '.casks[] | .token as $t | .artifacts[] | .app? // empty
             | "\($t)\t\(.[1].target? // .[0])"' \
    | while IFS=$'\t' read -r token app; do
        [[ -e /Applications/$app || -e $HOME/Applications/$app ]] || echo "$token ($app)"
      done
)
if [[ -z $missing_apps ]]; then ok "every cask's app is in /Applications"
else
  bad "casks installed but their app is missing (brew reinstall --cask <name>, or uninstall --force)"
  detail <<<"$missing_apps"
fi

echo "Stow links"
# shellcheck disable=SC2016 # the literal $HOME in the pattern is intended
read -r -a packages <<<"$(sed -nE 's/^stow --target="\$HOME" (.*)$/\1/p' install.sh)"
# A dry run prints nothing when every link is in place.
out=$(stow --no --verbose=1 --target="$HOME" "${packages[@]}" 2>&1 | grep -v '^WARNING: in simulation mode')
if [[ -z $out ]]; then
  ok "all ${#packages[@]} packages linked"
else
  bad "stow would make changes (stow --target=\"\$HOME\" ${packages[*]})"
  detail <<<"$out"
fi

echo "iTerm2 utilities"
# A link here means Stow folded the folder into the repo, so iTerm2's prefs,
# sockets and these links land in the working tree.
if [[ -L $HOME/.config/iterm2 ]]; then
  bad ".config/iterm2 is a link into the repo (rm it, mkdir it, re-run ./install.sh)"
fi
for util in cc-status it2; do
  if [[ -x $HOME/.config/iterm2/$util ]]; then ok ".config/iterm2/$util"
  else bad ".config/iterm2/$util missing or dangling (re-run ./install.sh)"; fi
done

echo "Broken links into the repo"
repo=$(pwd -P)
# Match case-insensitively: the clone may be at ~/Code or ~/code.
shopt -s nocasematch
broken=$(
  for spec in "$HOME:1" "$HOME/.config:3" "$HOME/.claude/rules:1" "$HOME/.claude/skills:1" \
              "$HOME/.ssh:1" "$HOME/Library/LaunchAgents:1"; do
    dir=${spec%:*} depth=${spec##*:}
    [[ -d $dir ]] || continue
    find "$dir" -maxdepth "$depth" -type l ! -exec test -e {} \; -print 2>/dev/null
  done | while IFS= read -r link; do
    target=$(readlink "$link")
    [[ $target == *code/dotfiles/* || $target == "$repo"/* ]] && echo "$link -> $target"
  done
)
shopt -u nocasematch
if [[ -z $broken ]]; then ok "none"; else bad "dangling links (remove them)"; detail <<<"$broken"; fi

echo "Claude Code plugins"
if ! command -v claude >/dev/null; then
  bad "claude not installed"
else
  want=$(jq -r '.enabledPlugins | to_entries[] | select(.value) | .key' claude/settings.base.json | sort)
  have=$(claude plugin list --json 2>/dev/null | jq -r '.[] | select(.enabled) | .id' | sort)
  missing=$(comm -23 <(echo "$want") <(echo "$have"))
  if [[ -z $missing ]]; then ok "all $(wc -l <<<"$want" | tr -d ' ') plugins installed and enabled"
  else bad "missing or disabled (claude plugin install / enable)"; detail <<<"$missing"; fi
fi

echo "Claude Code status line"
if [[ ! -e $HOME/.claude/statusline/statusline.sh ]]; then
  bad "not installed (re-run ./install.sh)"
elif [[ $(readlink "$HOME/.claude/statusline/Config.toml") != "$(pwd -P)/claude/statusline.toml" ]]; then
  bad "Config.toml isn't linked to claude/statusline.toml (re-run ./install.sh)"
else
  ok "installed, config linked"
fi

echo "Shell environment"
# pnpm comes from Homebrew. `corepack enable` under an asdf Node gives asdf a
# pnpm shim that sits ahead of Homebrew on PATH and fails under any Node
# version without corepack's pnpm.
pnpm_path=$(command -v pnpm || true)
if [[ $pnpm_path == "$(brew --prefix)/bin/pnpm" ]]; then ok "pnpm is Homebrew's"
else bad "pnpm resolves to ${pnpm_path:-nothing}, not Homebrew's (corepack disable pnpm under each asdf Node, then asdf reshim nodejs)"; fi
# git has no core.editor, so it follows $VISUAL/$EDITOR from .zshenv.
editor_cmd=${EDITOR:-}; editor_cmd=${editor_cmd%% *}
if [[ -z $editor_cmd ]]; then bad "EDITOR isn't set (see zsh/.zshenv; open a new shell)"
elif command -v "$editor_cmd" >/dev/null; then ok "EDITOR ($EDITOR) is on PATH"
else bad "EDITOR command $editor_cmd isn't on PATH"; fi
# Untracked files that shadow or split what the repo manages: ~/.gitconfig is
# read alongside git/.config/git/config, and history belongs in
# $XDG_STATE_HOME/zsh/history.
strays=()
for f in .gitconfig .zsh_history .zhistory; do [[ -e $HOME/$f ]] && strays+=("$HOME/$f"); done
if [[ ${#strays[@]} -eq 0 ]]; then ok "no stray ~/.gitconfig or history files"
else bad "stray files (move what you need into the repo or \$XDG_STATE_HOME/zsh/history, then delete)"
  printf '%s\n' "${strays[@]}" | detail; fi

echo "LaunchAgents"
for plist in macos/Library/LaunchAgents/dotfiles.*.plist; do
  label=$(basename "$plist" .plist)
  if launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then ok "$label loaded"
  else bad "$label not loaded (launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/$label.plist)"; fi
done

echo
if [[ $problems -eq 0 ]]; then echo "No drift found."; else echo "$problems problem(s) found."; exit 1; fi
