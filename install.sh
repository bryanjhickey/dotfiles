#!/bin/zsh

# Run from the repo root wherever this was called from: the Brewfiles, stow and
# claude/settings.base.json all resolve against the current directory.
cd "${0:A:h}" || exit 1

source scripts/progress.sh
PROGRESS_TOTAL=11

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
cyan='\033[0;36m'
dim='\033[2m'
bold='\033[1m'
reset='\033[0m'

# Format a duration in seconds as e.g. "1m 23s" or "12s".
fmt_duration() {
  local s=$1
  if [ "$s" -ge 60 ]; then printf "%dm %ds" $((s / 60)) $((s % 60))
  else printf "%ds" "$s"
  fi
}

# Wrap `brew bundle install` with a missing-items preview, timing, and a
# clear pass/fail summary. Single argument: Brewfile path.
brewfile_install() {
  local brewfile="$1"
  local check missing total start end rc

  printf "  ${dim}Checking %s…${reset}\n" "${brewfile:t}"
  check=$(brew bundle check --file="$brewfile" --verbose 2>&1)
  if echo "$check" | grep -q "The Brewfile's dependencies are satisfied."; then
    printf "  ${green}✓${reset} %s already satisfied\n" "${brewfile:t}"
    return 0
  fi

  # Brew bundle check --verbose emits lines like:
  #   → Tap homebrew/services needs to be installed.
  #   → Cask iterm2 needs to be installed or updated.
  # Strip the arrow + kind prefix and the trailing reason.
  missing=$(echo "$check" \
    | sed -nE 's/^[^A-Za-z]*(Tap|Formula|Cask|App) (.+) needs to be installed.*/\1\: \2/p')
  total=$(printf "%s" "$missing" | grep -c .)

  if [ "$total" -gt 0 ]; then
    printf "  ${cyan}↻${reset} ${bold}%d${reset} missing:\n" "$total"
    printf "%s\n" "$missing" | while IFS= read -r line; do
      printf "    ${dim}•${reset} %s\n" "$line"
    done
  else
    printf "  ${cyan}↻${reset} Brewfile not satisfied (couldn't enumerate items — running install).\n"
  fi
  printf "  ${dim}────────────────────────────────────${reset}\n"

  start=$(date +%s)
  brew bundle install --file="$brewfile" --verbose
  rc=$?
  end=$(date +%s)

  printf "  ${dim}────────────────────────────────────${reset}\n"
  if [ "$rc" -eq 0 ]; then
    printf "  ${green}✓${reset} %s satisfied in %s\n" "${brewfile:t}" "$(fmt_duration $((end - start)))"
  else
    printf "  ${red}✗${reset} brew bundle exited with code %d after %s\n" "$rc" "$(fmt_duration $((end - start)))"
    return "$rc"
  fi
}

echo ""
echo "${red}###############################################${reset}"
echo "${red}#        DO NOT RUN THIS SCRIPT BLINDLY       #${reset}"
echo "${red}#         YOU'LL PROBABLY REGRET IT...        #${reset}"
echo "${red}#                                             #${reset}"
echo "${red}#              READ IT THOROUGHLY             #${reset}"
echo "${red}#         AND EDIT TO SUIT YOUR NEEDS         #${reset}"
echo "${red}###############################################${reset}"
echo ""

progress "Choosing this Mac's profile"
source scripts/profile.sh

progress "Installing Xcode command line tools"
xcode-select --install 2>/dev/null || true

progress "Installing Homebrew and Brewfiles"
if ! command -v brew &>/dev/null; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
brew analytics off
# Base first, then the profile's layer. Every later step needs tools from
# these, so stop here if either fails.
for brewfile in ./Brewfile "./Brewfile.$DOTFILES_PROFILE"; do
  if ! brewfile_install "$brewfile"; then
    printf "\n${red}%s install failed — fix it and re-run. Stopping.${reset}\n" "${brewfile:t}"
    exit 1
  fi
done

progress "Linking dotfiles with Stow"
mkdir -p "$HOME/.config/zsh"
mkdir -p "$HOME/.config/git"
mkdir -p "$HOME/.config/raycast/scripts"
mkdir -p "$HOME/.ssh"
mkdir -p "$HOME/Library/LaunchAgents"
mkdir -p "$HOME/Library/Application Support/espanso/config"
mkdir -p "$HOME/Library/Application Support/espanso/match"
mkdir -p "$HOME/.claude/rules" "$HOME/.claude/skills"
# A real directory, not one Stow folds into a link to the repo: iTerm2 writes
# its prefs, sockets and an AppSupport link here, and install.sh adds the
# cc-status and it2 links below. Only the colour presets come from the repo.
mkdir -p "$HOME/.config/iterm2"
stow --target="$HOME" zsh git iterm2 macos espanso raycast ssh claude starship

# iTerm2's cc-status (called by the Claude Code hooks in settings.base.json)
# and it2 live inside the app. Stow refuses to stow absolute symlinks, and one
# in a package aborts every package, so link them here instead.
for util in cc-status it2; do
  ln -sfn "/Applications/iTerm.app/Contents/Resources/utilities/$util" "$HOME/.config/iterm2/$util"
done

# Claude Code rewrites settings.json as you use it, so it isn't stowed. Seed it
# from the versioned base on a fresh machine only; never overwrite a live one.
if [ ! -e "$HOME/.claude/settings.json" ]; then
  cp claude/settings.base.json "$HOME/.claude/settings.json"
  echo "  Seeded ~/.claude/settings.json from claude/settings.base.json"
fi

progress "Loading LaunchAgents"
# Bootstrap every agent we ship (xdg-env, brew-maintenance, …). Drop a
# new dotfiles.*.plist into the macos package and it's picked up here — no edit
# to this list. (N) is zsh's null-glob qualifier, so it's a no-op if none exist.
# Boot out first so a re-run reloads any plist that has changed.
for plist in "$HOME"/Library/LaunchAgents/dotfiles.*.plist(N); do
  launchctl bootout "gui/$(id -u)" "$plist" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$plist" 2>/dev/null || true
done

# XDG vars for GUI apps (iTerm2, Espanso, …) — set for the current session;
# the xdg-env agent above handles future logins.
launchctl setenv XDG_CONFIG_HOME "$HOME/.config"
launchctl setenv XDG_DATA_HOME "$HOME/.local/share"
launchctl setenv XDG_CACHE_HOME "$HOME/.cache"
launchctl setenv XDG_STATE_HOME "$HOME/.local/state"

progress "Installing Node.js via asdf"
# Node 24 is Vercel's default runtime, so local builds match deploys. Bump the
# major here when Vercel's default changes.
node_major=24
asdf plugin add nodejs 2>/dev/null || true
node_version=$(asdf latest nodejs "$node_major")
asdf install nodejs "$node_version"
asdf set -u nodejs "$node_version"

progress "Installing Claude Code plugins"
# The lists live in claude/settings.base.json (extraKnownMarketplaces and
# enabledPlugins) so there's one place to add a plugin. Both commands exit 0
# when there's nothing to do, so re-running is safe. (`claude plugin enable`
# exits 1 if already enabled — don't add it here.)
base=claude/settings.base.json
for repo in $(jq -r '.extraKnownMarketplaces[].source.repo' "$base"); do
  claude plugin marketplace add "$repo"
done
for plugin in $(jq -r '.enabledPlugins | to_entries[] | select(.value) | .key' "$base"); do
  claude plugin install "$plugin"
done

progress "Installing Claude Code status line"
# rz1989s/claude-code-statusline, which settings.base.json's statusLine runs.
# Its installer deletes and rebuilds ~/.claude/statusline, so it isn't stowed:
# install it once (run its installer again to update), then link the config.
# --preserve-statusline leaves settings.json alone; --skip-deps because the
# Brewfile already has what it needs (bash 4+, jq, coreutils).
if [ ! -e "$HOME/.claude/statusline/statusline.sh" ]; then
  installer=$(mktemp)
  curl -fsSL https://raw.githubusercontent.com/rz1989s/claude-code-statusline/main/install.sh -o "$installer"
  bash "$installer" --skip-deps --preserve-statusline
  rm -f "$installer"
fi
ln -sfn "$PWD/claude/statusline.toml" "$HOME/.claude/statusline/Config.toml"

progress "Installing fzf-git plugin"
if [ ! -d "$HOME/.config/fzf/fzf-git.sh" ]; then
  mkdir -p "$HOME/.config/fzf"
  git clone https://github.com/junegunn/fzf-git.sh.git "$HOME/.config/fzf/fzf-git.sh"
else
  echo "  Already installed, pulling latest..."
  git -C "$HOME/.config/fzf/fzf-git.sh" pull
fi

progress "Installing bat theme"
mkdir -p "$(bat --config-dir)/themes"
curl -so "$(bat --config-dir)/themes/tokyonight_night.tmTheme" \
  https://raw.githubusercontent.com/folke/tokyonight.nvim/main/extras/sublime/tokyonight_night.tmTheme
bat cache --build

progress "Setting macOS defaults"
# Opt-in. set-defaults.sh applies ~120 `defaults write` calls (Finder, keyboard,
# trackpad, screenshots, Aussie locale, Safari privacy, etc.); set-hostname.sh
# corrects macOS's hostname-suffix drift between Wi-Fi/wired networks. Read
# both before enabling. They prompt for sudo and require a logout to fully
# apply some settings.
echo "  Skipped — uncomment the lines below to enable"
# ./scripts/set-defaults.sh   # reads DOTFILES_PROFILE for Safari autofill and Bitwarden
# ./scripts/set-hostname.sh

printf "\n${green}All done! Restart your terminal for changes to take effect.${reset}\n"
