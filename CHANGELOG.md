# Changelog

Notable changes to this dotfiles repo, newest first. Format loosely based on
[Keep a Changelog](https://keepachangelog.com); since there are no semver
releases, entries are dated.

## 2026-12-22 — Computer name

### Added

- **Computer name** in the first-run questions. `scripts/profile.sh` asks for it (Enter keeps the current name), saves it as `COMPUTER_NAME` in `~/.config/dotfiles/profile.env`, and sets both the computer name and the `.local` network name when they don't match. `doctor.sh` reports a missing or changed name.

### Removed

- **The fixed `COMPUTER_NAME="virus"`** in `set-defaults.sh`, which named every Mac "virus".
- **`scripts/set-hostname.sh`.** It renamed the Mac to its network name, which would undo a name with spaces or punctuation. Re-running `install.sh` now fixes macOS's `-2` suffix instead.

## 2026-12-22 — Profiles: personal and City on a Hill

### Added

- **Profiles.** On its first run `install.sh` asks whether this Mac is `personal` or `coah` (City on a Hill) and saves the answer in `~/.config/dotfiles/profile.env`, outside the repo ([`scripts/profile.sh`](scripts/profile.sh)). `DOTFILES_PROFILE=coah ./install.sh` answers ahead of time. One profile per Mac. Plan from [`docs/research/dotfiles-profiles.md`](docs/research/dotfiles-profiles.md), option A, cut down: git identity, Stow packages and LaunchAgents are the same on every Mac, so none of them needed a per-profile mechanism.
- **Layered Brewfiles.** `Brewfile` is every Mac's base; `install.sh` then installs `Brewfile.personal` (Obsidian, Zotero, Calibre, Adobe Digital Editions, Things 3) or `Brewfile.coah` (Bitwarden, ClickUp, ProPresenter, Audacity, Slack).
- **`OBSIDIAN_VAULT`** on personal Macs, pointing at the iCloud vault "The Hivemind", set in `zsh/.config/zsh/profile-personal.zsh`. `.zshenv` loads the profile and its file, so non-interactive shells (AI tools) get it too.
- **`doctor.sh`** reports a missing profile and checks `Brewfile` plus this Mac's layer. **`check.sh`** checks every profile has a Brewfile and every Brewfile parses.
- **Profiles** in `CONTEXT.md`: *Profile*, *Base*, *Layer*.

### Changed

- **`set-defaults.sh`** reads the profile. Personal Macs keep Safari's password and card autofill on, for Apple's Passwords app; COAH Macs turn it off and add Bitwarden as a login item. Contacts and form autofill stay off everywhere.

### Removed

- **The daily-journal LaunchAgent** (6am date header in `~/Documents/journal.md`). `note`, the Raycast `journal` command and `scripts/journal.sh stamp` still work. On a Mac that had it: `launchctl bootout gui/$(id -u)/dotfiles.daily-journal` and delete the dangling link in `~/Library/LaunchAgents`.

## 2026-12-22 — pnpm by default

### Added

- **Slack, ClickUp and ProPresenter casks**, previously installed by hand on one Mac.
- **SSH rule** in `~/.claude/rules/global.md`: Claude keeps git on SSH and doesn't switch to HTTPS through `gh` when SSH fails.
- **`doctor.sh` checks**: casks whose app is missing from `/Applications` (`brew bundle check` passes for these), `pnpm` not being Homebrew's, an `$EDITOR` command that isn't on `PATH`, and stray `~/.gitconfig`, `~/.zsh_history` or `~/.zhistory` files.
- **pnpm rule** in `~/.claude/rules/global.md`: Claude uses pnpm for JavaScript and TypeScript work unless a project already uses another package manager.

### Fixed

- **`pnpm` failed** with "No version is set for command pnpm". `corepack enable` under older Node versions had given asdf a `pnpm` shim, which hid Homebrew's pnpm and broke under any Node version without corepack's pnpm. Turned off corepack's pnpm in those versions and rebuilt the shims, so Homebrew's pnpm runs everywhere.

### Removed

- **Railway and Stripe CLIs** and the `stripe/stripe-cli` tap from the Brewfile. Run them with `pnpm dlx @railway/cli` or install them again when needed.

## 2026-12-19 — Status line, Node 24, iTerm2 links

### Added

- **Brewfile**: `bash` (the status line needs bash 4+), `gitleaks`, `libpq`, `ocrmypdf`, `potrace`, the `adobe-digital-editions` cask (back again; its installer asks for an admin password), and Things 3 from the Mac App Store. Later: the `claude` (desktop), `wispr-flow`, `logos`, `audacity`, `google-drive` and `logi-options+` casks, for apps already installed by hand; Homebrew adopted the first four in place. Shift Desktop stays out: the `shift` cask is a different app. `.zshrc` puts keg-only `libpq`'s `psql` on `PATH`.
- **Claude Code status line**: `install.sh` installs [rz1989s/claude-code-statusline](https://github.com/rz1989s/claude-code-statusline) when it's missing and links its `Config.toml` to the versioned `claude/statusline.toml`. `doctor.sh` checks both.
- **`starship/` Stow package** for `~/.config/starship.toml`, which was on the machine but untracked. The prompt now shows the Node version in Node projects, and the git status counts lose their brackets, which ended in a stray space.
- **`settings.base.json`**: `statusLine`, `effortLevel: high`, `tui: fullscreen`, `remoteControlAtStartup`, `agentPushNotifEnabled` and `skipAutoPermissionPrompt`.

### Changed

- **`EDITOR` and `VISUAL`** set to `code --wait` in `.zshenv`; tools that ask for an editor fell back to vim. git's `core.editor` is gone, so git follows them and there's one place to change it.
- **zsh history** moved from `~/.zhistory` to `$XDG_STATE_HOME/zsh/history`, in line with the rest of the XDG layout. Move an existing `~/.zhistory` there by hand.
- **Node.js** defaults to the latest 24.x, Vercel's default runtime, instead of the latest release.
- **iTerm2 package** links each file instead of the whole folder. `~/.config/iterm2` was a link into the repo, so iTerm2's prefs, sockets and the `cc-status`/`it2` links from `install.sh` all landed in the working tree. `install.sh` now creates the folder before running Stow, and `doctor.sh` flags it if it becomes a link again.

### Removed

- **Antigravity `PATH` entry** from `.zshrc`. The app is gone, so its `bin` folder held only dead links.
- **`domt4/autoupdate` and `buo/cask-upgrade` taps.** `brew cu` was never used. `brew autoupdate` was still upgrading and cleaning up every 12 hours on one Mac, on top of the daily `dotfiles.brew-maintenance` agent, so it was deleted there before untapping.
- **`stats.mjs`**, a `zx` script from the first commit that listed a repo's most-changed files. Nothing used it and `zx` wasn't installed. `git log --name-only --format= | sort | uniq -c | sort -rn | head` does the same.
- **`python@3.11` and `pinentry-mac`** from the Brewfile. Nothing depended on them: uv manages Python versions, and there's no GPG signing to need a pinentry.

## 2026-12-19 — Fix drift found on this Mac

### Removed

- **Adobe Digital Editions** from the Brewfile. It's no longer used, and its installer needs an admin password, which stopped `install.sh`.

### Fixed

- **SSH `Include ~/.ssh/config.local`** moved to the top. After `Host github.com` it only applied to GitHub, and it has to come before the defaults to override them.
- **zsh completion**: `compinit` was never run, so Tab completion for git, brew, gh and fzf's `**` didn't work. Its dump goes to `$XDG_CACHE_HOME/zsh/`.
- **Duplicate pnpm `PATH` block** in `.zshrc`; kept the `$PNPM_HOME/bin` one.
- **Git editor** and `edit-zsh` used `agy` (Antigravity), which isn't installed; now `code`.
- **`git-lfs`** added to the Brewfile: the git config requires its filter.
- **iTerm2 `cc-status` and `it2` links** are made by `install.sh` instead of being committed. They were absolute symlinks into `iTerm.app`, and Stow refuses those, which aborted linking for every package. `check.sh` now fails on any absolute symlink in the repo, and `doctor.sh` checks both links exist.
- **Repo path**: `note` and the Raycast journal command find the repo from their own symlink instead of assuming `~/code/dotfiles`; `doctor.sh` matches `~/Code` too, so it now sees dangling links there.

## 2026-12-10 — Claude Code config, checks and doctor

### Added

- **`claude/` Stow package**: `~/.claude/rules/global.md` (global instructions) and personal skills: `unslop`, plus `how` and `why` adapted from Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack), each with its MIT `LICENSE`. `settings.json` isn't stowed; `install.sh` seeds it from `claude/settings.base.json` only when missing. Background in [`docs/research/global-claude-config.md`](docs/research/global-claude-config.md).
- **Claude Code plugins step** in `install.sh`, reading marketplaces and plugins from `claude/settings.base.json`.
- **[`scripts/check.sh`](scripts/check.sh)** and a GitHub Actions job running it: `zsh -n`, `shellcheck`, JSON and plist validation, and a `stow` dry run. `shellcheck` joins the Brewfile.
- **[`scripts/doctor.sh`](scripts/doctor.sh)**: reports drift between the repo and the machine.
- **`dotfiles.brew-maintenance` LaunchAgent**: daily Homebrew update, upgrade and cleanup at 9am.

### Changed

- `install.sh` runs from any directory, stops if the Brewfile install fails, and boots LaunchAgents out before bootstrapping so edited plists reload.
- Hardcoded `/Users/bryanhickey` paths replaced with `$HOME` or `~/`.

### Removed

- The once-a-day Homebrew block in `.zshrc` (replaced by the LaunchAgent).
- `git/gitignore` (stowed to a stray `~/gitignore`), `oh-my-zsh/cobalt2.zsh-theme` and the `obsidian/` scaffold.

## 2026-05-29 — Derive the LaunchAgent bootstrap list

### Changed

- `install.sh` now loops over `~/Library/LaunchAgents/dotfiles.*.plist` (zsh `(N)` null-glob) instead of bootstrapping each agent by name. A new `dotfiles.*.plist` dropped into the `macos` package is picked up automatically — no hardcoded list to edit. The `mkdir` (anti-folding) and `stow` lines are intentionally left explicit: the stow package list can't be auto-derived (not every top-level dir is a package).

## 2026-05-29 — Finish dropping calibre-import

The `calibre-import` LaunchAgent was deleted on 2026-05-20, but its caller, script, and docs were left dangling. Completing that removal so nothing points at a file that no longer exists.

### Removed

- `scripts/inbox-to-calibre.sh` — the ebook auto-import script. Its only trigger (the watch agent) was already gone, yet the docstring still claimed it was plist-triggered.
- `install.sh` `launchctl bootstrap` line for `dotfiles.calibre-import.plist` — bootstrapped a file that hadn't existed since 2026-05-20 (a silent no-op).
- `README.md` references — the Calibre auto-import bullet, the "Calibre inbox importer" agent mention (now two agents, not three), and `dotfiles.calibre-import.plist` from the install step's bootstrap list.

Calibre and Adobe Digital Editions casks stay in the Brewfile — the app is still installed, just no longer managed by the dotfiles.

## 2026-05-29 — Unify journal capture

### Added

- **`scripts/journal.sh`** — the single home for plain-text journal capture. Two subcommands: `note <text…>` appends a timestamped line (`YYYY-MM-DD HH:MM — text`), `stamp` appends a day header (`## Friday 29 May 2026`). The path to `~/Documents/journal.md` lives here and nowhere else.
- **[`CONTEXT.md`](CONTEXT.md)** — domain vocabulary for the repo, starting with the journal-capture terms (Journal, Note, Stamp, journal module) and the Journal-vs-Obsidian distinction.

### Changed

- `note()` in [`zsh/.config/zsh/notes.zsh`](zsh/.config/zsh/notes.zsh), the Raycast `journal` command, and the `dotfiles.daily-journal.plist` LaunchAgent are now thin adapters over `scripts/journal.sh`. Each had reimplemented the append logic, and the plist's comment had drifted — it claimed to route through `note` but inlined its own `printf` with a different format. One module, one format, one place to change. `obs`/`daily` (Obsidian capture) are untouched.

### Removed

- ~14 lines of duplicated journal-append logic across the three callers.

## 2026-05-08 — Drop Karabiner + Hammerspoon

### Removed

- `karabiner/` Stow package and the `karabiner-elements` Brewfile cask. Karabiner-Elements writes to `~/.config/karabiner/karabiner.json` directly, so the live config and `automatic_backups/` remain on disk untouched.
- `hammerspoon/` Stow package (the five Lua modules — `init`, `windows`, `apps`, `darkmode`, `reload`) and the `hammerspoon` Brewfile cask.
- Hammerspoon login-item line from `scripts/set-defaults.sh`.
- Karabiner/Hammerspoon entries from `install.sh` (mkdir, stow line, XDG comment) and from `README.md` (Keyboard & windowing section, first-time setup steps, structure tree).

## 2026-05-04 — Multi-phase non-developer rollout

Four self-contained phases shipped over an evening, each its own commit.

### Added

- **Karabiner-Elements** package ([`karabiner/.config/karabiner/karabiner.json`](karabiner/.config/karabiner/karabiner.json)) — Caps Lock as Escape on tap and Hyper (⌃⌥⇧⌘) on hold; Shift+Shift recovers Caps Lock; standard fn function-key mapping.
- **Hammerspoon** package — five Lua modules under [`hammerspoon/.hammerspoon/`](hammerspoon/.hammerspoon/):
  - `init.lua` defines the Hyper modifier set, loads modules, shows a load toast.
  - `windows.lua` — Hyper+H/J/K/L for halves, U/I/N/, for quarters, M maximise, C centre-70%, ←/→ to move between monitors.
  - `apps.lua` — table-driven Hyper+letter app focus/launch (`B` Chrome, `T` iTerm, `E` VS Code, `O` Obsidian, `S` Slack, `G` Logos, `Z` Zotero, `F` Finder, `P` Preview, `W` WhatsApp, `0` for `hs.expose`).
  - `darkmode.lua` — listens for `AppleInterfaceThemeChangedNotification` and swaps wallpaper between black/silver. Replaces the deleted `dark-mode-notify` Swift+plist chain.
  - `reload.lua` — `hs.pathwatcher` on `~/.hammerspoon/`, calls `hs.reload()` on save.
- **Raycast script commands** ([`raycast/.config/raycast/scripts/`](raycast/.config/raycast/scripts/)) — `daily-note.sh` opens `obsidian://daily`; `journal.sh` appends a timestamped line to `~/Documents/journal.md`; `weather.sh` fetches wttr.in (refresh every 30 min); `lock-screen.sh` runs `pmset displaysleepnow`.
- **`note` / `obs` / `daily` shell quick-capture** ([`zsh/.config/zsh/notes.zsh`](zsh/.config/zsh/notes.zsh)) — sourced from `.zshrc`. `note` always works; `obs` requires `$OBSIDIAN_VAULT`; `daily` opens today's note via the URL scheme.
- **Espanso study triggers** ([`espanso/.../match/study.yml`](espanso/Library/Application%20Support/espanso/match/study.yml)) — markdown footnote pair, bracketed scripture reference, ~20 Bible book abbreviations, citation skeleton.
- **Calibre auto-import** — [`scripts/inbox-to-calibre.sh`](scripts/inbox-to-calibre.sh) plus a LaunchAgent watch `~/Downloads` and `~/Documents/Digital Editions/`. New ebook-shaped files are moved into the Calibre library via `calibredb add`. Skips silently while Calibre is open and re-fires on next file add. Notifies via `osascript` on completion.
- **Daily-journal LaunchAgent** ([`dotfiles.daily-journal.plist`](macos/Library/LaunchAgents/dotfiles.daily-journal.plist)) — fires at 06:00 daily, appends a date header (`## Friday 04 May 2026`) to `~/Documents/journal.md`.
- **SSH config** package ([`ssh/.ssh/config`](ssh/.ssh/config)) — `UseKeychain`, `AddKeysToAgent`, ServerAlive timers, GitHub host alias. Ends with `Include ~/.ssh/config.local` for per-machine overrides (gitignored).
- **Login items** block in `set-defaults.sh` — registers Bitwarden, Stats, Raycast, Hammerspoon via `osascript` (idempotent — checks `exists login item` first).
- **Time Machine excludes** script ([`scripts/time-machine-excludes.sh`](scripts/time-machine-excludes.sh)) — `tmutil addexclusion` for build artefacts, language toolchain caches, Docker container dirs, Homebrew cellar, and a `~/code/*/` sweep for `node_modules`, `.next`, `dist`, `build`, `target`, `.turbo`, `.nuxt`, `.svelte-kit`, `.venv`, `__pycache__`.
- **Obsidian scaffold** ([`obsidian/README.md`](obsidian/README.md)) — package documentation explaining what to track (`community-plugins.json`, `hotkeys.json`, snippets/templates) and what to ignore (`workspace.json`, plugin caches, theme code) when a vault is wired up later.

### Changed

- **`scripts/set-defaults.sh`**: added an Australian-locale block (en-AU, AUD, Centimeters, Celsius, DD/MM/YYYY date format) and a Safari privacy block (no autofill of credentials/cards/contacts/forms, Do-Not-Track, full-URL display, Develop menu enabled).
- **Brewfile**: added `karabiner-elements`, `hammerspoon`, `calibre` casks.
- **`install.sh`**: stow line now covers `zsh git iterm2 macos espanso karabiner hammerspoon raycast ssh`. The "Loading LaunchAgents" step bootstraps `dotfiles.{xdg-env,calibre-import,daily-journal}.plist`.
- **README.md**: bootstrap section moved to the top with an 8-step description; new "What's Included" sections for Terminal, Keyboard & Window Automation, Notes & Reading, SSH, System Maintenance.
- **`.gitignore`**: defensive globs for SSH keys (`id_rsa`, `id_ed25519`, both with and without `.pub`), `*.pem`, `*.key`, `known_hosts`, `authorized_keys`, plus `ssh/.ssh/config.local`.

### Removed

- Entire `install/` directory (953-line `macos.sh` plus four pre-Stow bootstrap scripts, all orphaned and unreferenced).
- `scripts/dark-mode-notify.{swift,plist}`, `scripts/onSwitchDarkMode.sh`, `scripts/{pre,post}-link.sh`, `scripts/links.prop` — broken third-party Swift listener whose plist hardcoded `/Users/bryanjhickey/`. Replaced by `hammerspoon/.hammerspoon/darkmode.lua`.
- `scripts/macos-hide-menubar.applescript` — unused, never wired anywhere.

### Fixed

- **`scripts/set-defaults.sh` line 17** used Unicode smart quotes (`‘…’`) instead of straight quotes, which would have failed shell parsing on the `osascript -e` invocation. The bug had been there since the file was first added.
- Step counter in `set-defaults.sh` (`TOTAL=11`) didn't match the 10 actual `progress()` calls. Now correctly `TOTAL=13` after the Aussie locale, Safari privacy, and login-items additions.

### Security

- `match/secrets.yml` pattern documented in `obsidian/README.md` so future packages know to keep PII / tokens / passwords in local-only files outside git.

## 2026-05-02 — Hyper → iTerm2 + Espanso restructure + visual brew bundle

### Added

- **iTerm2** Stow package ([`iterm2/.config/iterm2/`](iterm2/.config/iterm2/)) with Monokai Pro and Monokai Pro Octagon `.itermcolors` colour presets.
- **Espanso v2 layout** ([`espanso/Library/Application Support/espanso/`](espanso/Library/Application%20Support/espanso/)) — `config/default.yml` for global settings, `match/base.yml` for date/time triggers. PII (emails, phone, ABN) split into a local-only `match/secrets.yml` that's not symlinked, not in the repo, and gitignored as belt-and-braces.
- **macOS LaunchAgent** ([`macos/Library/LaunchAgents/dotfiles.xdg-env.plist`](macos/Library/LaunchAgents/dotfiles.xdg-env.plist)) — exports `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME`, `XDG_STATE_HOME` to the GUI session at login. Without this, GUI-launched apps (Hyper/Electron etc.) don't inherit the XDG vars from `zsh/.zshenv` and fall back to legacy paths. See [vercel/hyper#137](https://github.com/vercel/hyper/issues/137).
- **`brewfile_install` wrapper** in `install.sh` — preflight `brew bundle check --verbose` enumerates missing items as a checklist with counts; runs `brew bundle install --verbose` so per-package output streams; ends with a timed pass/fail summary.

### Changed

- **Brewfile** synced to actually-installed packages. Removed stale entries (Hyper cask, Calibre, Logos, Logi Options+, Microsoft Office, OneDrive, Wispr Flow). Added `iterm2`, `affinity`, `antigravity`, `cleanmymac`, `firefox`, `microsoft-teams`, `ngrok` casks; `biome`, `coreutils`, `curl`, `docker-compose`, `git-filter-repo`, `pinentry-mac`, `poppler`, `python@3.11`, `railway`, `starship`, `tmux`, `uv` formulae; MAS entries for Bitwarden and WhatsApp.
- **`.gitignore`** reinforced against the iTerm2 "Save changes to folder" feature, which created an `AppSupport` symlink back to `~/Library/Application Support/iTerm2/` (exposing saved sessions, Notes, scripts, profile data through the repo path) plus a `sockets/` directory.

### Removed

- Hyper `hyper/` Stow package (Hyper hadn't seen a meaningful upstream commit in ~2 years; the canary 4.x channel rolled back to 3.4.1 mid-debug; its config-format whiplash made it a poor target).

## 2026-03-27 — Stow-based structure overhaul

Repo reorganised around GNU Stow + Brewfile + a single `install.sh` bootstrap. Pre-Stow link scripts retired; each tracked tool became a Stow package whose internal layout mirrors where its files should land relative to `$HOME`. Starship prompt added. README rewritten.

(See [`a43a86b`](https://github.com/bryanjhickey/dotfiles/commit/a43a86b) for the full diff. Earlier history pre-dates this changelog.)
