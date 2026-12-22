# Dotfiles

My personal macOS setup — the shell I live in, the terminal I look at, the keyboard tricks I'd rather not re-learn on a new machine, and the small automations that take a polite-but-bare laptop and turn it into something I want to use. Managed with [GNU Stow](https://www.gnu.org/software/stow/) for symlinks and [Homebrew](https://brew.sh/) for everything installable.

See [`CHANGELOG.md`](CHANGELOG.md) for what's changed lately.

## 🚀 Quick start

```bash
git clone https://github.com/bryanjhickey/dotfiles.git ~/code/dotfiles
cd ~/code/dotfiles
./install.sh
```

On the first run `install.sh` asks two things: which **profile** this Mac is, `personal` or `coah` (City on a Hill), and its **computer name** (Enter keeps the current one). The profile picks the Mac's extra apps and settings; the name is set for Finder, AirDrop and the local network (`<name>.local`). Both are saved in `~/.config/dotfiles/profile.env` so later runs don't ask. `DOTFILES_PROFILE=coah COMPUTER_NAME=pulpit ./install.sh` skips the questions. To change either, edit that file and re-run.

`install.sh` is safe to re-run. Read it before you run it. There's a [step-by-step breakdown further down](#what-installsh-actually-does) if you'd rather know what you're agreeing to first.

A few apps need one-time UI setup Stow can't issue — see [First-time setup on a fresh Mac](#first-time-setup-on-a-fresh-mac) below.

## 🧭 The setup, briefly

### 🐚 Shell I live in

[zsh](https://www.zsh.org/) configured the [XDG-compliant way](https://wiki.archlinux.org/title/XDG_Base_Directory) — only `~/.zshenv` lives at `$HOME`; everything else is under `~/.config/zsh/`. The shell does most of my non-coding work too (file navigation, scratch arithmetic, ad-hoc data wrangling), so it's worth investing in.

The pieces I'd be lost without:

- **[Starship](https://starship.rs/)** prompt. Git status, language version detection, no flicker, no `.zshrc` mess. Replaced an oh-my-zsh setup that had grown spooky.
- **[fzf](https://github.com/junegunn/fzf)** as the universal fuzzy picker, with **[fd](https://github.com/sharkdp/fd)** as its filesystem backend (faster than `find`, sane defaults). Plus **[fzf-git.sh](https://github.com/junegunn/fzf-git.sh)** for `Ctrl-G`-flavoured git pickers — branch, file, hash, remote, all interactive. Worth the keybind by itself.
- **[zoxide](https://github.com/ajeetdsouza/zoxide)** in place of `cd`. Aliased so `cd foo` jumps to the project I've visited most that matches "foo". Once you internalise it, going back to `cd ../../some/path` feels archaic.
- **[eza](https://eza.rocks/)** in place of `ls` (icons + colour, tree mode is one flag away).
- **[bat](https://github.com/sharkdp/bat)** in place of `cat` (syntax highlighting, page on long output).
- **[thefuck](https://github.com/nvbn/thefuck)** for typo correction. Aliased to `fk` so muscle memory doesn't fight me.
- **[direnv](https://direnv.net/)** for per-directory env vars — secrets, project-specific PATH, that sort of thing.
- **[zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)** + **[zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)** for fish-like ergonomics in zsh.

Homebrew maintenance (`brew update && brew upgrade && brew cleanup`) runs daily at 9am from the `dotfiles.brew-maintenance` LaunchAgent, logging to `~/.brew_maintenance.log`. Saves the "wait, when did I last update brew" stutter.

### 🖥 The terminal itself

[**iTerm2**](https://iterm2.com/) — actively maintained, native (not Electron), and forgiving of plugin experiments. I tried Hyper for a while and bailed when its canary 4.x channel rolled back to 3.4.1 mid-debug; the upstream repo hadn't seen a meaningful commit in close to two years.

The dotfiles ship two **Monokai Pro** colour presets (the standard one and the Octagon variant) plus the **MesloLGS Nerd Font** cask, which gives `eza` and Powerlevel10k their icon glyphs. iTerm2 stores most of its other prefs in a binary plist that's not really worth versioning, so the dotfiles deliberately skip that — there's a one-time UI walkthrough in [First-time setup](#first-time-setup-on-a-fresh-mac).

### 🌳 Git, tuned for actually reading diffs

- [**delta**](https://github.com/dandavella/delta) as the diff pager — side-by-side, syntax-highlighted, line numbers. Once you've used it you can't go back.
- **`merge.conflictstyle = zdiff3`** — three-way conflict markers. Saved me hours on gnarly merges; if you've never tried it, do.
- Short aliases: `co`, `ci`, `st`, `br`, plus `lg` (compact graph log) and `grog` (the same but more decorated). Nothing fancy, just muscle memory.
- A global `~/.config/git/ignore` so I don't `.gitignore`-update every project for the same `.DS_Store` and editor-swap-files.

### 🎯 Launcher

**[Raycast](https://www.raycast.com/)** — Spotlight replacement and command palette. The dotfiles ship a few script commands: `daily-note` (opens my Obsidian daily note), `journal` (timestamped capture to a file), `weather` (wttr.in via curl), `lock-screen`. Raycast preferences themselves live in a sandboxed app container and don't version cleanly — Raycast Pro's cloud sync handles that side.

### 📚 Capturing thoughts, scriptures, and books

I do a lot of reading and note-taking — both for theological study at Ridley and for general knowledge work. The setup leans into that:

- **[Espanso](https://espanso.org/)** for text expansion. The dotfiles ship `match/base.yml` (date and time stamps for daily notes — `;date`, `ddate`, `ttime`) and `match/study.yml` (markdown footnote pair, bracketed scripture references, ~20 Bible book abbreviations like `;gen` → `Genesis`, plus a citation skeleton). Anything sensitive (personal email, phone, ABN) lives in a sibling `match/secrets.yml` that's a real local file — not symlinked, not committed, gitignored as belt-and-braces.
- **`note <text>`**, **`obs <text>`**, **`daily`** — three tiny shell functions in [`zsh/.config/zsh/notes.zsh`](zsh/.config/zsh/notes.zsh). `note` always works (appends a timestamped line to `~/Documents/journal.md`); `obs` targets today's daily note inside `$OBSIDIAN_VAULT`; `daily` opens it in Obsidian via the URL scheme. `note` and the Raycast `journal` command both funnel through one script ([`scripts/journal.sh`](scripts/journal.sh)), so the timestamp format and file path live in exactly one place. Personal Macs set `$OBSIDIAN_VAULT` to my iCloud vault in [`profile-personal.zsh`](zsh/.config/zsh/profile-personal.zsh), loaded from `.zshenv` so AI tools' shells see it too.
- **Obsidian** is installed via `Brewfile.personal`; its vault config isn't tracked yet. When it is, track `community-plugins.json`, `hotkeys.json`, snippets and templates, and ignore `workspace.json` and friends, which rewrite on every focus change.

### 🧹 Quiet machine maintenance

The bits that just need to *be there*:

- **macOS LaunchAgent** [`dotfiles.xdg-env.plist`](macos/Library/LaunchAgents/dotfiles.xdg-env.plist) exports `XDG_CONFIG_HOME` and friends to the GUI session at login. macOS GUI apps don't inherit your shell environment — without this, anything you launch from Dock or Finder ignores `$XDG_CONFIG_HOME` even though `.zshenv` sets it. Took me a while to figure out, documented in [vercel/hyper#137](https://github.com/vercel/hyper/issues/137) for context.
- **SSH config** at [`ssh/.ssh/config`](ssh/.ssh/config) — `UseKeychain`, `AddKeysToAgent`, ServerAlive timers, GitHub host alias. Per-machine bits (work hostnames, bastion IPs) go in `~/.ssh/config.local` (gitignored). Defensive `.gitignore` patterns block `id_rsa`, `id_ed25519`, `*.pem`, `*.key`, `known_hosts`, `authorized_keys` from ever being staged.
- **Time Machine excludes** ([`scripts/time-machine-excludes.sh`](scripts/time-machine-excludes.sh)) — `tmutil addexclusion` for build artefacts, language toolchain caches, Docker container dirs, and a `~/code/*/{node_modules,.next,dist,build,target,…}` sweep. Run once after Time Machine is configured; idempotent.
- **macOS defaults** ([`scripts/set-defaults.sh`](scripts/set-defaults.sh)) — opinionated system preferences: fast key repeat, tap-to-click, Finder showing hidden files and full POSIX paths, screenshots as PNG, Australian locale (en-AU, AUD, Centimeters, Celsius, DD/MM/YYYY), Safari privacy (no autofill of contacts or forms; passwords and cards come from Apple's Passwords app on personal Macs and Bitwarden on COAH Macs, where Safari's autofill is off), Develop menu, login items for Stats and Raycast, plus Bitwarden on COAH Macs. It reads the saved profile, so run `install.sh` first. Disabled by default in `install.sh`; uncomment the line at the bottom when you're ready to apply.

### 🍺 What's in the Brewfiles

Three files: every Mac gets `Brewfile`, then the layer for its profile.

- **`Brewfile`** (every Mac), roughly 60 entries:
  - **Dev**: git, gh, gitleaks, pnpm, asdf, Docker, libpq (`psql`), Claude Code, uv, ngrok
  - **CLI**: fzf, fd, ripgrep, bat, eza, zoxide, lazygit, jq, tmux, starship
  - **Documents**: pandoc, poppler, ocrmypdf, potrace
  - **Apps**: VS Code, iTerm2, Figma, Raycast, Espanso, Affinity, Logos, Wispr Flow, Google Drive, Spotify
  - **Comms**: WhatsApp, Zoom
  - **Mac App Store**: CleanMyMac
- **`Brewfile.personal`**: Obsidian, Zotero, Calibre, Adobe Digital Editions, and Things 3 from the App Store.
- **`Brewfile.coah`**: Bitwarden, ClickUp, ProPresenter, Audacity, Slack.

`brew bundle dump --force` lists everything installed, so use it to spot what's missing rather than to overwrite `Brewfile`: it would put every layer's apps in the base file.

## 🏗 How the repo is shaped

```
dotfiles/
├── Brewfile             # Homebrew dependencies for every Mac
├── Brewfile.personal    # …plus these on personal Macs
├── Brewfile.coah        # …or these on City on a Hill Macs
├── install.sh           # One-shot bootstrap, safe to re-run
├── scripts/             # profile.sh, set-defaults.sh, time-machine-excludes.sh, journal.sh
├── zsh/        git/        iterm2/      espanso/
├── raycast/    macos/      ssh/         claude/
├── starship/
└── CHANGELOG.md
```

Each top-level folder named after a tool is a **Stow package**. Its internal layout mirrors where files should land relative to `$HOME`. So `git/.config/git/config` in the repo becomes `~/.config/git/config` after `stow git`. You don't move files around; you describe where they live.

A few patterns I lean on:

- **Always pass `--target="$HOME"`** to Stow. Its default target is the parent of the current directory (`~/code/`, here), which silently lands symlinks in the wrong place. The bootstrap script always uses the explicit form.
- **Secrets stay local.** Anything sensitive — personal email, phone, work hostnames, throwaway test passwords — goes in a sibling file outside the symlinked one and gets gitignored. Espanso loads every `*.yml` in `match/`, so `match/base.yml` (committed) and `match/secrets.yml` (local-only) coexist. Same pattern for SSH (`config` + `config.local`).
- **LaunchAgents over cron.** macOS doesn't have crontab in any meaningful way; launchd is the right tool. Two agents live in [`macos/Library/LaunchAgents/`](macos/Library/LaunchAgents/): XDG env exporter and daily Homebrew maintenance. Adding new ones is a copy-paste of the plist shape.
- **Claude Code: version what I wrote, not what it writes.** The `claude` package stows only `~/.claude/rules/global.md` (global instructions, loaded in every session) and my personal skills, including `how` and `why` adapted from Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack) and `unslop` derived from her [noodle](https://github.com/poteto/noodle) version (MIT; each carries its LICENSE). `settings.json` isn't stowed because Claude rewrites it constantly; `install.sh` seeds it from `claude/settings.base.json` only when it's missing. The status line is [rz1989s/claude-code-statusline](https://github.com/rz1989s/claude-code-statusline): its installer owns `~/.claude/statusline/`, so only my `Config.toml` is versioned, as `claude/statusline.toml`, and `install.sh` links it in. `~/.claude/CLAUDE.md` stays a local file for machine-only notes. Third-party skills installed with the `skills` CLI (`npx skills add`, which links them into `~/.claude/skills` from `~/.agents/skills`) stay machine-local too: reinstall them when a Mac needs them. Background in [`docs/research/global-claude-config.md`](docs/research/global-claude-config.md).
- **Profiles add, they don't fork.** A Mac is base plus one profile, `personal` or `coah`. A profile only adds things: a Brewfile layer, a `profile-<name>.zsh` sourced from `.zshenv`, and a few branches in `set-defaults.sh`. Every Mac links the same Stow packages, so nothing in the repo is copied per profile. The saved choice lives outside the repo, in `~/.config/dotfiles/profile.env`.
- **Idempotent vs convergent.** Most steps in `install.sh` are idempotent (no-op if already done). The Brewfile install is *convergent* — it'll upgrade casks when upstream has a newer version, so it does real work on re-run, just nothing destructive.

## 🛠 What `install.sh` actually does

Eleven steps. Re-runnable.

Run it from anywhere; it changes to the repo root first. It stops if a Brewfile install fails, because every later step needs those tools.

1. **Profile and name** — [`scripts/profile.sh`](scripts/profile.sh) reads `~/.config/dotfiles/profile.env`, or asks `personal` or `coah` and the computer name, and saves the answers. `DOTFILES_PROFILE=…` and `COMPUTER_NAME=…` on the command line answer ahead of time. If the Mac's name or `.local` name doesn't match, it sets both with `sudo scutil`. That also undoes the `-2` macOS adds after a network name clash.
2. **Xcode CLT** — `xcode-select --install`. No-op if installed.
3. **Homebrew + Brewfiles** — installs Homebrew if missing, then runs the wrapped `brewfile_install` on `Brewfile` and then `Brewfile.<profile>`: pre-flights `brew bundle check --verbose` to enumerate missing items as a clean checklist, runs the install with real-time per-package output, and prints a timed pass/fail summary at the end.
4. **Stow** — `stow --target="$HOME" zsh git iterm2 macos espanso raycast ssh claude starship`. It creates `~/.config/iterm2` first so Stow links the colour presets one by one instead of linking the whole folder to the repo, which would put iTerm2's prefs and sockets in the working tree. Then it links iTerm2's `cc-status` and `it2` and seeds `~/.claude/settings.json` from `claude/settings.base.json` if it doesn't exist.
5. **LaunchAgents** — boots out and re-bootstraps every `dotfiles.*.plist` in `~/Library/LaunchAgents`, so a re-run reloads edited agents.
6. **Node.js** — latest 24.x via `asdf`, set as the default. 24 is Vercel's default runtime; change `node_major` in `install.sh` when that moves. pnpm is the package manager, from Homebrew rather than corepack, so it works under every Node version; it switches itself to the version a project pins in `packageManager`. Don't run `corepack enable`: asdf turns corepack's `pnpm` into a shim that hides Homebrew's and fails under any Node version where corepack isn't enabled.
7. **Claude Code plugins** — adds the marketplaces and installs the plugins declared in `claude/settings.base.json`. Safe to re-run.
8. **Claude Code status line** — runs the claude-code-statusline installer if it isn't installed, then links `~/.claude/statusline/Config.toml` to `claude/statusline.toml`.
9. **fzf-git** — clones [junegunn/fzf-git.sh](https://github.com/junegunn/fzf-git.sh) into `~/.config/fzf/`.
10. **bat theme** — downloads Tokyo Night `tmTheme`, rebuilds bat's syntax cache.
11. **macOS defaults** — opt-in. Read `scripts/set-defaults.sh`, then uncomment the call at the bottom of `install.sh` to enable.

## ✅ Checks

`./scripts/check.sh` runs static checks without changing anything: `zsh -n` on the zsh files, `shellcheck` on the bash scripts, that every profile has a Brewfile and every Brewfile parses, JSON and plist validation, and a `stow` dry run of every package on the `install.sh` stow line. GitHub Actions runs the same script on every push and pull request.

`./scripts/doctor.sh` reports drift on this machine, also without changing anything: no saved profile or computer name, a computer name that no longer matches the saved one, missing items from `Brewfile` or this Mac's profile layer, casks whose app has been deleted from `/Applications`, stow links that aren't in place, dangling links into the repo, Claude Code plugins from `claude/settings.base.json` that aren't installed, a missing or unlinked status line, a `~/.config/iterm2` that has become a link into the repo, `pnpm` resolving somewhere other than Homebrew, an `$EDITOR` that isn't on `PATH`, a stray `~/.gitconfig`, `~/.zsh_history` or `~/.zhistory`, and LaunchAgents that aren't loaded. Each problem comes with the command that fixes it.

## ✨ First-time setup on a fresh Mac

A handful of things macOS won't let an installer do automatically. Each is a one-time click:

1. **Raycast** — Settings → Extensions → ⊕ → *Add Script Directory* → `~/.config/raycast/scripts`. The `daily-note`, `journal`, `weather`, `lock-screen` commands appear in search.
2. **iTerm2** — minimal manual config:
   - **Color preset.** Settings → Profiles → Colors → Color Presets → *Import…* → pick `~/.config/iterm2/Monokai Pro.itermcolors` (or the Octagon variant). Then Color Presets → Monokai Pro to apply.
   - **Font.** Settings → Profiles → Text → Font → MesloLGS Nerd Font, 13pt. *Use a different font for non-ASCII text* off.
   - **Working directory.** Settings → Profiles → General → Working Directory → *Reuse previous session's directory*.
   - **Optional plist sync.** Settings → General → Preferences → tick *Load preferences from a custom folder or URL*, point at `~/.config/iterm2/`. iTerm2 will offer to copy current settings into that folder — accept. Then tick *Save changes to folder when iTerm2 quits*. The plist then lives in `~/.config/iterm2/`, outside the repo (it holds user paths, and `.gitignore` blocks it as a backstop), so this only keeps iTerm2's prefs in one predictable place.

## ➕ Adding a new package

To track a new tool's config (`tmux` as an example):

1. Mirror the destination path under `$HOME`:
   ```bash
   mkdir -p tmux/.config/tmux
   mv ~/.config/tmux/tmux.conf tmux/.config/tmux/tmux.conf
   ```
2. Stow it:
   ```bash
   stow --target="$HOME" tmux
   ```
3. Add the package name to the `stow` line in [`install.sh`](install.sh) so a fresh bootstrap picks it up.
4. Add any new dependencies to `Brewfile` (or a profile's layer) and run `brew bundle --file=<that file>`.

For sensitive bits, see the [secrets pattern](#how-the-repo-is-shaped) — keep a sibling local file alongside the symlinked config and gitignore it.

## 🔄 Updating

After pulling new commits, re-run the bootstrap:

```bash
cd ~/code/dotfiles
git pull
./install.sh
```

Or just the parts you need:

```bash
brew bundle --file=./Brewfile && brew bundle --file="./Brewfile.$DOTFILES_PROFILE"    # New deps only
stow --target="$HOME" zsh git iterm2 macos espanso raycast ssh claude starship  # Re-link
```

⚠️ **Don't run `./install.sh` while another `brew bundle` is in flight** — the 9am `brew-maintenance` LaunchAgent can collide with it on the same download and you'll get a "process has already locked" error. Wait for the background job to finish (or `pkill -f "brew (bundle|fetch|upgrade)"` if it's stuck) before re-running.
