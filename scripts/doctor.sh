#!/usr/bin/env bash
# Report drift between this repo and the machine. Changes nothing; run
# ./install.sh (or the command it suggests) to fix what it finds.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

problems=0
ok() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
bad() { printf '  \033[31m✗\033[0m %s\n' "$1"; problems=$((problems + 1)); }
detail() { sed 's/^/      /'; }

echo "Homebrew"
if out=$(brew bundle check --file=Brewfile --verbose 2>&1); then
  ok "Brewfile satisfied"
else
  bad "Brewfile has missing items (brew bundle install)"
  grep -E 'needs to be installed' <<<"$out" | detail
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

echo "LaunchAgents"
for plist in macos/Library/LaunchAgents/dotfiles.*.plist; do
  label=$(basename "$plist" .plist)
  if launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then ok "$label loaded"
  else bad "$label not loaded (launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/$label.plist)"; fi
done

echo
if [[ $problems -eq 0 ]]; then echo "No drift found."; else echo "$problems problem(s) found."; exit 1; fi
