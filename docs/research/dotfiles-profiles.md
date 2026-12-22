# Personalising the dotfiles install: per-profile, per-machine options chosen in the terminal

Researched 2026-12-19, for `bryanjhickey/dotfiles` (Stow + zsh `install.sh`, macOS only). Nothing in the repo was changed. **Revision 2** (same day) works through an independent review: it fixes the `stow -D` safety claim, the bugs in the sketch, and how the sketch fits `check.sh`/`doctor.sh`, and adds Dotter, dotdrop, omakub and macOS app preferences. See [§8 Changes in revision 2](#8-changes-in-revision-2).

**Legend:** **[V]** means I checked it against a primary source (official docs, the actual file on GitHub, or a local test, linked or described). **[U]** means I could not verify it, or it is my inference. Local tests ran in a scratchpad sandbox with a fake `$HOME`, real `stow` 2.4.1, git 2.56.1 and zsh 5.9.

## Contents

1. [TL;DR and recommendation](#1-tldr-and-recommendation)
2. [What in this repo needs to vary](#2-what-in-this-repo-needs-to-vary)
3. [Survey of approaches](#3-survey-of-approaches)
   - 3.1 chezmoi · 3.2 yadm · 3.3 Stow-based per-host selection · 3.4 Dotbot · 3.5 rcm · 3.6 Nix · 3.7 Ansible · 3.8 Homebrew Brewfile patterns · 3.9 Git identity · 3.10 Interactive prompting tools · 3.11 Hand-rolled bootstraps that ask questions · 3.12 Dotter · 3.13 dotdrop · 3.14 macOS app preferences
4. [Ranked options for this repo](#4-ranked-options-for-this-repo)
5. [Sketch of the recommended option](#5-sketch-of-the-recommended-option-a), with a ~25-line prompt step tested in a sandbox
6. [Gotchas](#6-gotchas)
7. [Versions and sources](#7-versions-checked-on-2026-12-19)
8. [Changes in revision 2](#8-changes-in-revision-2)

---

## 1. TL;DR and recommendation

- **Keep Stow and `install.sh`. Add a small "profile" step.** The best fit, the least work, and it keeps live-edit symlinks.
  1. **Ask on the first run only.** `scripts/profile.sh` (about 25 lines, [§5.2](#52-the-prompt-step-scriptsprofilesh-tested)) asks five or six questions with zsh's `read`, showing a `[default]` that Enter accepts. Nothing needs installing before Homebrew. Answers go to `~/.config/dotfiles/profile.env`, outside the repo. Later runs just source it. To change an answer, edit the file, or delete it and run again.
  2. **Two profile kinds only: `personal` and `work`.** Everything about a particular company (email, hosts, extra apps) lives in machine-local files (`profile.env`, `~/.config/dotfiles/Brewfile.local`, `~/.ssh/config.local`, `~/.config/git/*.inc`), or in a private overlay repo (option B). **Nothing company-specific is committed**, because the repo is public [V: `gh repo view` → `"visibility":"PUBLIC"`].
  3. **Brewfile in layers:** `Brewfile` (core dev tools), `brew/Brewfile.personal` (Logos, Spotify, WhatsApp, Zotero, `mas` apps…), and an optional machine-local `Brewfile.local`. `install.sh` runs the existing `brewfile_install` once per layer, the way warmlogic/dotfiles does.
  4. **Git identity in `~/.config/git/config.local`,** pulled in by `[include]` and written with `git config --file …`. **Never `git config --global`:** through the Stow symlink it writes into the repo [V, local test].
  5. **Optional Stow packages decide what gets linked:** `espanso`, `raycast`, `macos-personal` (daily-journal agent) and `macos-brew-owner` (brew-maintenance agent).
     - Not linking a plist is the only reliable way to keep launchd from loading it at login.
     - The package list moves to a small shared `stow-packages` file. `install.sh`, `check.sh` and `doctor.sh` all read it. Both scripts currently parse the literal `stow` line, so that line has to change too [V: changed copies pass `check.sh` in a sandbox].
     - **Pass `--no-folding` whenever unstowing.** Plain `stow -D` can turn `~/Library/LaunchAgents` into a symlink to the repo [V, local test].
  6. **Homebrew owner:** on a second macOS account where another user owns `/opt/homebrew`, skip `brew bundle` (or use `brew as-brew-user bundle`, which needs sudoers setup) and don't link the brew-maintenance agent.
  7. **Repo location:** link `~/.dotfiles` to wherever the repo was cloned, and point the plist at `$HOME/.dotfiles/...`.
- **Consider Dotter (option C)** if you later want light templating *and* symlinks: it is the closest drop-in for "Stow plus per-machine package selection".
- **Consider chezmoi (option D)** if many files need templated content or password-manager secrets. Its prompts (`promptChoiceOnce` …) are exactly "ask once at install", but migrating means renaming every file, rewriting `install.sh` as `run_*` scripts, and mostly giving up symlinks.
- **Separate macOS user accounts on one Mac** is the case that bites hardest: Homebrew prefix ownership, `mas` needing admin rights and a per-account App Store sign-in, launchd, `/tmp` log paths. See [§6](#6-gotchas).

---

## 2. What in this repo needs to vary

From reading `/Users/bryanhickey/code/dotfiles` on 2026-12-19:

| Item | Where | Today | Varies by |
|---|---|---|---|
| Git name/email, `github.user` | `git/.config/git/config` (stowed symlink) | hard-coded personal values | profile |
| Commit signing | not configured | — | profile (optional) |
| SSH hosts and keys | `ssh/.ssh/config` already has `Include ~/.ssh/config.local` first | per-machine file exists as a pattern | profile/machine |
| Repo path | `README.md` (`~/code/dotfiles`), `macos/Library/LaunchAgents/dotfiles.daily-journal.plist` (`"$HOME/code/dotfiles/scripts/journal.sh"`), `scripts/doctor.sh` (`*code/dotfiles/*` fallback) | assumed `~/code/dotfiles`. `install.sh` already does `cd "${0:A:h}"`, so it is location-independent itself | machine/user |
| Apps | single `Brewfile`: dev tools mixed with Logos, Spotify, WhatsApp, Zotero, Calibre, Audacity, mas CleanMyMac/Things 3… | one list | profile |
| LaunchAgents | `macos` package links all `dotfiles.*.plist`. `install.sh` bootstraps every one | all-or-nothing | profile and account (brew-maintenance only makes sense for the Homebrew prefix owner) |
| `$OBSIDIAN_VAULT` | `zsh/.config/zsh/notes.zsh` uses `: ${OBSIDIAN_VAULT:=""}`. Its error hint (line 28) says to set it "in ~/.zshenv", which is a Stow link into the public repo | set by hand | profile |
| Stow package list | `stow --target="$HOME" zsh git iterm2 macos espanso raycast ssh claude starship`. `scripts/check.sh` (CI) and `scripts/doctor.sh` both **parse this exact line** with `sed`, and README line 116 quotes it | fixed | profile |
| Claude settings | seeded once from `claude/settings.base.json` | same plugins everywhere | possibly profile |
| macOS defaults/hostname | `scripts/set-defaults.sh`, `set-hostname.sh` (commented out) | manual opt-in | machine (hostname is per *machine*, not per macOS user) |

There is **no zsh local hook** yet: `.zshrc` sources `notes.zsh` but nothing like `~/.config/zsh/local.zsh`. `.gitignore` already ignores `ssh/.ssh/config.local`, `**/.env`, `job-specific.sh`, espanso `secrets.yml`.

---

## 3. Survey of approaches

### 3.1 chezmoi

**How it works.** The source directory (`~/.local/share/chezmoi`) holds files with encoded names (`dot_zshrc`, `private_dot_ssh/`, `*.tmpl`). `chezmoi apply` renders them as **real files** into `$HOME`. Machine differences are handled by four things:

- **Config template plus prompts.** At `chezmoi init`, `.chezmoi.toml.tmpl` is rendered into `~/.config/chezmoi/chezmoi.toml`. The `prompt*Once` functions ask only when the value is not already stored [V] ([setup guide](https://www.chezmoi.io/user-guide/setup/)).
  - Signature [V]: `promptChoiceOnce map path prompt choices [default]` ([reference](https://www.chezmoi.io/reference/templates/init-functions/promptChoiceOnce/)).
  - The init functions are `promptBool(Once)`, `promptChoice(Once)`, `promptInt(Once)`, `promptMultichoice(Once)`, `promptString(Once)`, `exit`, `writeToStdout` [V].
  - Non-interactive flags [V] ([`chezmoi init`](https://www.chezmoi.io/reference/commands/init/)): `--promptString/--promptBool/--promptChoice/--promptMultichoice/--promptInt 'prompt=value,…'` and `--promptDefaults` pre-answer prompts. `--prompt` forces `*Once` prompts to ask again. `--apply` and `--one-shot` handle the rest.
- **Templates** (`*.tmpl`, Go `text/template` plus sprig) branch on `.chezmoi.os`, `.chezmoi.hostname`, and your own data [V] ([machine-to-machine differences](https://www.chezmoi.io/user-guide/manage-machine-to-machine-differences/)).
- **`.chezmoiignore` is itself a template**, e.g. `{{ if ne .chezmoi.hostname "work-laptop" }} .work {{ end }}` [V, same page]. `.chezmoidata.*` / `.chezmoidata/` files supply static data such as package lists.
- **Scripts**: `run_`, `run_once_` and `run_onchange_` scripts in `.chezmoiscripts/` (can be templates) handle brew bundle, macOS defaults and so on.

**Real repos:**

- **twpayne/dotfiles** (the chezmoi author) [V] [`home/.chezmoi.toml.tmpl`](https://github.com/twpayne/dotfiles/blob/master/home/.chezmoi.toml.tmpl). Flags (`$work`, `$personal`, `$headless`, `$ephemeral`) are worked out from the hostname, and he only prompts for unknown hosts when there is a TTY:
  ```
  {{-   else if eq $hostname "zrh-mpl3s" -}}
  {{-     $work = true -}}
  {{-   else if stdinIsATTY -}}
  {{-     $headless = promptBoolOnce . "headless" "headless" -}}
  {{-     $shell = promptChoiceOnce . "shell" "shell" $shells -}}
  ...
  {{- $email := "twpayne@gmail.com" -}}
  {{- if $work -}}{{- $email = "tpayne@akamai.com" -}}{{- end -}}
  ```
  On darwin he reads `scutil --get LocalHostName` because `.chezmoi.hostname` is unreliable on macOS. Note: in the current file the darwin branch uses `:=` inside the `if`, which shadows the variable rather than reassigning it. So that workaround looks like a no-op as written [U: my reading of Go template scoping].
- **ryjo1026/dotfiles**: a work/personal profile on macOS with a templated Brewfile [V].
  - [`.chezmoi.toml.tmpl`](https://github.com/ryjo1026/dotfiles/blob/main/.chezmoi.toml.tmpl): every value can come from a `CHEZMOI_*` env var, so headless installs never prompt. Otherwise it prompts once:
    ```
    {{- $profile := env "CHEZMOI_PROFILE" -}}
    {{- if not $profile -}}
    {{-   $profile = promptStringOnce . "profile" "Machine profile (work/personal)" -}}
    {{- end -}}
    ...
    {{-   $gitSigningKey = promptStringOnce . "gitSigningKey" "Git signing key path" (printf "~/.ssh/id_ed25519_%s.pub" (eq $profile "work" | ternary "work" "personal")) -}}
    ```
  - [`dot_Brewfile.tmpl`](https://github.com/ryjo1026/dotfiles/blob/main/dot_Brewfile.tmpl):
    ```
    {{ if eq .profile "personal" -}}
    cask "claude-code@latest"
    {{ else if eq .profile "work" -}}
    cask "codex"
    brew "teleport"
    {{ end -}}
    ```
  - [`run_after_brew-bundle.sh.tmpl`](https://github.com/ryjo1026/dotfiles/blob/main/.chezmoiscripts/run_after_brew-bundle.sh.tmpl) deliberately avoids `run_onchange_`: its comment says chezmoi records such a script as done "the moment it exits, which for a backgrounded bundle means 'done' the moment it forks", so a failed bundle would never be retried. It stores a sha256 stamp only after success.
  - [`.chezmoiignore`](https://github.com/ryjo1026/dotfiles/blob/main/.chezmoiignore) drops work-only files: `{{- if ne .profile "work" }} .claude/hooks/statusline-track.sh {{- end }}`.
- **gwenwindflower/dotfiles** [V]:
  - [`.chezmoi.toml.tmpl`](https://github.com/gwenwindflower/dotfiles/blob/main/.chezmoi.toml.tmpl): `{{- $profile := promptChoiceOnce . "profile" "Machine profile" (list "personal" "work") "personal" -}}`.
  - [`.chezmoidata/packages.yaml`](https://github.com/gwenwindflower/dotfiles/blob/main/.chezmoidata/packages.yaml) has `core` / `personal` / `work` lists for taps, formulae and casks.
  - The install script concatenates them, `{{- $casks := concat $hb.casks.core (index $hb.casks .profile | default (list)) -}}`, then pipes them into `brew bundle --no-upgrade --file=/dev/stdin`.
- A write-up of moving **from Stow to chezmoi**: [rednafi.com, "Migrating from GNU stow to chezmoi" (2026-06-12)](https://rednafi.com/misc/chezmoi/) [V]. Main points: Stow symlinks leave every machine's clone dirty, `chezmoi add`/`re-add`/`edit --apply` is the new workflow, and putting a Brewfile hash in a script reruns `brew bundle` only on change.

**Secrets.** Template functions exist for 1Password, Bitwarden (`bitwarden`, `bitwardenFields`, `bitwardenAttachment`, `bitwardenSecrets`, `rbw`), Keychain, pass, Vault, Proton Pass and others [V] ([Bitwarden page](https://www.chezmoi.io/user-guide/password-managers/bitwarden/)). Example: `{{ (bitwardenFields "item" "example.com").token.value }}`.

**Symlink mode.** `mode = "symlink"` makes chezmoi symlink to the source file, but only if the target "is a regular file and is not encrypted, executable, private, or a template" [V] ([target types](https://www.chezmoi.io/reference/target-types/)). Every templated file is still a copy.

**Pros:** the most complete solution. Prompt-once-and-persist is built in, templates, ignore-by-condition, secrets, run-once scripts, the `chezmoi diff` preview.

**Cons:** a new tool and file-naming scheme. Files are copies by default, so editing in place no longer edits the repo. Go-template syntax is noisy. `install.sh`'s logic would be spread across many `run_*` scripts. Overkill for a single user whose variation is mostly "which apps, which email".

**Fit / migration effort:** **High.** Every Stow package becomes chezmoi source names: `dot_config/zsh/...`, the LaunchAgents under `Library/LaunchAgents/`, and so on. `install.sh` steps become `.chezmoiscripts/run_*`. `claude/settings.json` seeding maps nicely to `create_`: "Ensure that the file exists, and create it with contents if it does not" [V] ([source-state attributes](https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/reference/source-state-attributes.md)). Probably 1–2 days to do carefully.

### 3.2 yadm

**How it works.** yadm is a bare git repo whose work-tree is `$HOME`. Variation comes from **alternate files** with a `##` suffix [V] ([alternates](https://yadm.io/docs/alternates)):

- Syntax: `##<condition>[,<condition>,…]`. Attributes: `arch`/`a`, `class`/`c`, `default`, `distro`/`d`, `distro_family`/`f`, `extension`/`e`, `hostname`/`h`, `os`/`o`, `template`/`t`, `user`/`u`. Prefix with `~` to negate. Values are case-insensitive.
- Alternates become **symlinks** to the best-scoring file. A template always outranks symlink conditions, then the file with more conditions wins, and `##default` is the fallback.
- Class is machine-local and set by hand: `yadm config local.class Work`. Add more with `yadm config --add local.class <other>`.
- **Templates** (`##template`, `##template.esh`, `##template.j2`) "will be processed to create or overwrite files", i.e. real files, not links [V] ([yadm.1](https://github.com/yadm-dev/yadm/blob/master/yadm.1)). Variables: `yadm.class`, `yadm.classes`, `yadm.os`, `yadm.hostname`, `yadm.user`, `env.VAR`. Only `{% if %}`/`{% else %}`/`{% endif %}` and `{% include %}`, no `elif` [V] ([templates](https://yadm.io/docs/templates)).
- `~/.config/yadm/bootstrap` is the install script hook (run by `yadm bootstrap`).

**Real repos (prompting for class in bootstrap):**

- **bkono/yadm-dotfiles** [V] [`.config/yadm/bootstrap`](https://github.com/bkono/yadm-dotfiles/blob/HEAD/.config/yadm/bootstrap). It has class-specific Brewfiles: `.Brewfile##os.Darwin`, `.Brewfile##os.Darwin,class.Personal`, `.gitconfig.local##class.Personal`.
  ```bash
  if [ -t 0 ]; then
    class=$(yadm config --get local.class)
    if [ -z "$class" ]; then
      echo "Is this a personal or work machine?"
      select choice in "Personal" "Work"; do
        yadm config local.class $choice
        yadm alt
        break;
      done
    fi
  fi
  ```
- **jcgay/dotfiles** [V]:
  - [bootstrap](https://github.com/jcgay/dotfiles/blob/HEAD/.config/yadm/bootstrap) uses the same `select` pattern and gates a work-only LaunchAgent on `[ "$(yadm config local.class)" = "Work" ]`. Only the `bootstrap` call is gated, though: the plist itself is linked for every class, so launchd would still load it at the next login (see §6.4).
  - [`.gitconfig##template`](https://github.com/jcgay/dotfiles/blob/HEAD/.gitconfig%23%23template):
    ```
    [user]
    	name = Jean-Christophe Gay
    {% if yadm.class == "Work" %}
    	email = jean-christophe.gay@vidal.fr
    {% else %}
    	email = contact@jeanchristophegay.com
    {% endif %}
    ```
- **timo-reymann/dotfiles** [V]: `.ssh/config##class.work` / `.ssh/config##default`, with a bootstrap that `read`s the class.

**Pros:** alternates are symlinks, close to how Stow feels. The class is persisted per machine by yadm itself. Small tool.

**Cons:** the files live directly in `$HOME`'s git work-tree, so there are no Stow packages and selection is per file, not per package. The template language is weak. Migrating means flattening every package into home-relative paths.

**Fit / effort:** **Medium-high.** It doesn't add much over "Stow plus local files" for this repo, and you lose package-level selection.

### 3.3 GNU Stow-based per-host or per-profile selection

**Facts about Stow 2.4.1** [V] ([manual](https://www.gnu.org/software/stow/manual/stow.html), which "describes GNU Stow 2.4.1 (8 September 2024)". Local `stow --version` is 2.4.1, the latest tag on [aspiers/stow](https://github.com/aspiers/stow)):

- **No templating or conditional content**: the manual only describes linking. Any per-profile *content* has to come from an include mechanism in the target program (git `[include]`, ssh `Include`, zsh `source`) or from files generated by the install script.
- `.stow-local-ignore`: Perl regexes, one per line, in a package's top directory. It *replaces* `~/.stow-global-ignore` and the built-in defaults for that package. Useful to keep template sources or READMEs inside a package without linking them.
- `--dotfiles` maps `dot-foo` to `.foo`. `--no-folding` stops directory symlinks (this repo uses `mkdir -p` before `stow` for the same effect).
- **A conflict in any package aborts every package in the same command** [V, local test]. Stowing `pkg pkg2` where both provide `.cfg/a` printed `existing target is stowed to a different package … All operations aborted.` So profile overlays must not ship the same file as a base package; the variable part has to be a *different* file pulled in by an include.
- `stow -D pkg` on a package that isn't stowed exits 0 [V, local test]. **But exit 0 doesn't make it safe: unstowing can *refold* a directory into a symlink to the repo, even for a package that was never stowed** [V, local test, details in [§6.2](#6-gotchas)]. Always pass `--no-folding` to `stow -D`. The `mkdir -p` trick in `install.sh` prevents folding on stow, not refolding on unstow.

**Real repos:**

- **rdrachmanto/dotfiles** [V] [`deploy`](https://github.com/rdrachmanto/dotfiles/blob/HEAD/deploy): `--type de|server` picks a layer, then a per-hostname package:
  ```bash
  stow common
  if [ "$TYPE" == "de" ]; then
    stow de
  fi
  stow "$(hostname)"
  ```
- **drjole/arch** [V] [`install.sh`](https://github.com/drjole/arch/blob/HEAD/install.sh): `stow shared` then `if [[ -d "$(hostname)" ]]; then stow "$(hostname)"; fi`. It also `mkdir -p`s targets first so Stow links files rather than folding directories (the same trick this repo uses).

**Fit / effort:** **Low.** This is the natural extension of the current repo. The selection key should be an **explicit profile answer**, not `hostname`. For separate macOS users on one Mac the hostname is the same, and `set-hostname.sh` rewrites it anyway.

### 3.4 Dotbot

**How it works.** A YAML config (`install.conf.yaml`) lists `link`, `create`, `shell` and `clean` directives. It is vendored as a git submodule with an `install` shim [V] ([README](https://github.com/anishathalye/dotbot/blob/master/README.md)). Link entries accept `if:`, described as "Execute this in your `$SHELL` and only link if it is successful", and `./install --only link` / `--except shell` run a subset [V].

**Profiles pattern** [V] ([Dotbot wiki → Tips and Tricks](https://github.com/anishathalye/dotbot/wiki/Tips-and-Tricks), "How can I have different groups of tasks for different hosts"):

- One YAML per program in `meta/configs/`, profiles as plain lists in `meta/profiles/<name>`, and a shared `meta/base.yaml`.
- `install-profile` reads a profile file line by line and runs Dotbot once per config: `./install-profile <profile> [<configs...>]`.
- `install-standalone <configs...>` runs individual configs. Configs ending `-sudo` run under sudo.
- Excerpt:
  ```bash
  while IFS= read -r config; do
      CONFIGS+=" ${config}"
  done < "${META_DIR}/${PROFILES_DIR}/$1"
  ...
  for config in ${CONFIGS} ${@}; do
      echo -e "$(<"${BASE_DIR}/${META_DIR}/${BASE_CONFIG}${CONFIG_SUFFIX}")\n$(<"${BASE_DIR}/${META_DIR}/${CONFIG_DIR}/${config%"$suffix"}${CONFIG_SUFFIX}")" > "$configFile"
      "${BASE_DIR}/${META_DIR}/${DOTBOT_DIR}/${DOTBOT_BIN}" -d "${BASE_DIR}" -c "$configFile"
  done
  ```
  The wiki points to [ecarlson94/dotbot-template](https://github.com/ecarlson94/dotbot-template/wiki) for a fuller version.

**Pros:** "profile = a list of named configs" is a clean idea. `if:` gives conditional links.

**Cons:** Python dependency plus submodule. No templating. No prompting (you pass the profile as an argument). It replaces Stow without adding much.

**Fit / effort:** **Medium.** **Steal the idea, not the tool**: a profile file listing Stow packages and Brewfile layers is exactly what option A does.

### 3.5 rcm (thoughtbot)

**How it works** [V] ([`rcup.1`](https://github.com/thoughtbot/rcm/blob/main/man/rcup.1), [`rcrc.5`](https://github.com/thoughtbot/rcm/blob/main/man/rcrc.5)):

- `rcup` symlinks files from one or more dotfiles dirs.
- `host-<HOSTNAME>/` directories install only on that host. `-B HOSTNAME` overrides the computed hostname.
- `tag-<name>/` directories install only with `-t <name>` or the `TAGS` set in `~/.rcrc`.
- `DOTFILES_DIRS` lists several source dirs. "Any overlapping rc files will use the first result, not the last" [V] ([`rcm.7`](https://github.com/thoughtbot/rcm/blob/main/man/rcm.7.mustache)).

**Real repo:** thoughtbot/dotfiles [V] ([`rcrc`](https://github.com/thoughtbot/dotfiles/blob/main/rcrc)) uses `DOTFILES_DIRS="$HOME/dotfiles-local $HOME/dotfiles"`. That is a *private overlay repo* that wins over the public one. Plus `*.local` hooks: `gitconfig` has `[include] path = ~/.gitconfig.local`, and `zshrc` has `[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local` [V]. The [README](https://github.com/thoughtbot/dotfiles/blob/main/README.md) lists `~/dotfiles-local/{aliases,gitconfig,zshrc,vimrc,tmux.conf}.local` [V].

**Pros:** tags and hosts as directories is very close to Stow packages. The overlay-repo idea suits a **public** repo with private company bits.

**Cons:** yet another link manager. `host-` is hostname-keyed (bad for multi-user). The latest tag is v1.3.6 and development is quiet [V: tags API].

**Fit:** keep Stow, but **borrow the overlay-repo and `*.local` ideas** (option B).

### 3.6 Nix: home-manager / nix-darwin (brief)

- home-manager standalone uses `homeConfigurations.<name> = home-manager.lib.homeManagerConfiguration { … modules = [ ./home.nix ]; }`, set up with `nix run home-manager/release-26.11 -- init --switch` [V] ([standalone flake docs](https://github.com/nix-community/home-manager/blob/master/docs/manual/nix-flakes/standalone.md)).
- nix-darwin uses `darwinConfigurations."Johns-MacBook" = nix-darwin.lib.darwinSystem { modules = [ ./configuration.nix ]; }` [V] ([README](https://github.com/nix-darwin/nix-darwin/blob/master/README.md)). It has a `homebrew` module with `brews`, `casks`, `masApps` and `onActivation.cleanup` [V] ([modules/homebrew.nix](https://github.com/nix-darwin/nix-darwin/blob/master/modules/homebrew.nix)).
- home-manager's `programs.git.includes` takes `condition` (maps to `includeIf`) [V] ([modules/programs/git.nix](https://github.com/nix-community/home-manager/blob/master/modules/programs/git.nix)).
- Per-host selection means one attribute per `user@host` or machine in `flake.nix`, sharing modules.
- **Cost:** installing Nix (a `/nix` volume on macOS), learning the Nix language, every file generated read-only into the store, slow first evaluations. Total rewrite. **It conflicts with the owner's "simplest thing" preference.** Not recommended.

### 3.7 Ansible (brief)

- **geerlingguy/mac-dev-playbook** [V] ([README](https://github.com/geerlingguy/mac-dev-playbook/blob/master/README.md), [main.yml](https://github.com/geerlingguy/mac-dev-playbook/blob/master/main.yml)):
  - `vars_files: default.config.yml`, then `include_vars` with `with_fileglob: "{{ playbook_dir }}/config.yml"`, so an optional, gitignored `config.yml` overrides any variable (e.g. `homebrew_installed_packages`, `mas_installed_apps`).
  - Roles are gated with `when:`, e.g. `mas` only when the list is non-empty.
- Per-host variation in general uses inventory `host_vars/` / `group_vars/`. Ansible also has `vars_prompt` for interactive input [U: not re-checked this session].
- **Cost:** a Python/Ansible install before anything else, YAML/Jinja everywhere, slow runs. The useful idea, an **optional local override file of defaults**, is cheap to copy in zsh.

### 3.8 Homebrew: Brewfile patterns

Facts [V]:

- `brew bundle --file=PATH`, and `--file=-` reads stdin (from `brew bundle --help` on Homebrew 7.0.21 locally).
- Path resolution in [`bundle/brewfile.rb`](https://github.com/Homebrew/brew/blob/HEAD/Library/Homebrew/bundle/brewfile.rb): `--global` → `$HOMEBREW_BUNDLE_FILE_GLOBAL`, then `$HOMEBREW_USER_CONFIG_HOME/Brewfile`, then `~/.Brewfile`. Otherwise `--file` → `$HOMEBREW_BUNDLE_FILE` → `./Brewfile`.
- A Brewfile is Ruby, evaluated with `instance_eval(@input, @path.to_s)` ([`bundle/dsl.rb`](https://github.com/Homebrew/brew/blob/HEAD/Library/Homebrew/bundle/dsl.rb)). So `if`, `unless`, `ENV[...]`, `__dir__` and `instance_eval(File.read(...))` all work.
- **Big gotcha, verified locally:** `brew` scrubs the environment before running the Brewfile. Only `HOMEBREW_*` variables and a short allowlist reach `ENV`. The allowlist includes `HOME`, `USER`, `PATH`, `SHELL`, `TERM`, `TMPDIR`, `SSH_AUTH_SOCK`, `LOGNAME`, `PWD`, and also `CI` and `GITHUB_ACTIONS` (re-tested).
  - `DOTFILES_PROFILE=acme brew bundle list` saw **nothing**, and `FOO_BAR` was missing from `ENV.keys`.
  - `HOMEBREW_DOTFILES_PROFILE=acme` worked.
  - So any env-driven Brewfile must use a `HOMEBREW_`-prefixed name. That is why bendrucker uses `HOMEBREW_DOTFILES_CORE_ONLY` and hoppsen uses `ENV["USER"]`.
- `cat Brewfile brew/Brewfile.acme | brew bundle --file=-` works [V, local `brew bundle list --all --file=-`].

**Real repos:**

- **warmlogic/dotfiles** [V]: `Brewfile.common` plus `Brewfile.personal` *or* `Brewfile.work`, selected by a flag ([README](https://github.com/warmlogic/dotfiles/blob/HEAD/README.md), [`02-brew.sh`](https://github.com/warmlogic/dotfiles/blob/HEAD/02-brew.sh)):
  ```bash
  # Usage: ./02-brew.sh [--work]
  brew bundle --file=Brewfile.common || bundle_failed=true
  brew bundle --file="Brewfile.$PROFILE" || bundle_failed=true
  ```
  Its README also says to sign in to the Mac App Store before running if Brewfiles contain `mas`.
- **hoppsen/macos-setup** [V] [Brewfile](https://github.com/hoppsen/macos-setup/blob/HEAD/Brewfile): `cask "prusaslicer" if ENV["USER"] == "hoppsen"`. Keyed on username, which suits "one macOS user per company".
- **bendrucker/dotfiles** [V] [Brewfile](https://github.com/bendrucker/dotfiles/blob/HEAD/Brewfile): redefines `cask`/`mas`/`brew` inside `if ENV['CI']` and skips extras when `ENV['HOMEBREW_DOTFILES_CORE_ONLY']` is set.
- **JoshQuaintance/dotfiles** [V] [Brewfile](https://github.com/JoshQuaintance/dotfiles/blob/HEAD/Brewfile): `unless ENV["HOMEBREW_BUNDLE_NO_CASKS"] == "1"` … `end`.
- **crispgm/dotfiles** [V] [Brewfile](https://github.com/crispgm/dotfiles/blob/HEAD/Brewfile): `if ENV.key? 'CI'`.
- A code search for `Brewfile.work` turns up dozens of repos (e.g. davzoku, realshaunoneill, Sarangk90, arnoldsandoval `packages/darwin/Brewfile.work`) [V: `gh search code`]. Separate per-profile Brewfiles are the dominant pattern.
- **thoughtbot/laptop** [V] ([`mac`](https://github.com/thoughtbot/laptop/blob/main/mac), [README](https://github.com/thoughtbot/laptop/blob/main/README.md)) sources `~/.laptop.local` at the end. The README example is `brew bundle --file=- <<EOF … EOF`, i.e. machine-local extra packages outside the repo.

**Recommendation for this repo:** use **separate files run in sequence** (warmlogic style) rather than Ruby conditionals. Each file is a plain list, `brew bundle check` works per file with the existing `brewfile_install`, and there are no env-scrubbing surprises. Commit only `Brewfile` and `brew/Brewfile.personal`. Company apps go in a **machine-local** `~/.config/dotfiles/Brewfile.local` (or an overlay repo), because the repo is public.

### 3.9 Git identity

Facts [V] ([git-config docs](https://git-scm.com/docs/git-config), local git 2.56.1):

- `[include] path = …` inlines another file at that point. Values read later win, so put the include **at the end** to override. Tilde is expanded. A **relative path is resolved relative to the including file**. Through a Stow symlink that means relative to the *symlink's* directory (`~/.config/git/`), not the repo [V, local test with a symlinked config].
- A **missing include file is silently ignored** [V, local test: `git config` returned the other values, rc 0]. So the tracked config can always reference `~/.config/git/config.local`.
- `includeIf` keywords:
  - `gitdir:` (since 2.13 [V, RelNotes 2.13.0]): a trailing `/` matches recursively and `~/` expands to `$HOME`.
  - `gitdir/i:` is the case-insensitive form.
  - `onbranch:`.
  - `hasconfig:remote.*.url:` (since 2.36 [V, RelNotes 2.36.0]). Included files "are not allowed to contain remote URLs".
  - **new `worktree:`** (git 2.56 [V, RelNotes 2.56.0]).
- Example from the docs:
  ```
  [includeIf "hasconfig:remote.*.url:https://example.com/**"]
  	path = foo.inc
  ```
- **This repo specifically:** `git/.config/git/config` is a Stow symlink. **`git config --global user.email X` writes through the symlink into the tracked repo file** [V, local test: the repo-side file gained the `[user]` section]. Install-time identity must be written with `git config --file ~/.config/git/config.local …`.
- Patterns in the wild:
  - holman writes `git/gitconfig.local.symlink` from an `.example` with `sed` after prompting (§3.11).
  - thoughtbot uses `[include] path = ~/.gitconfig.local` [V].
  - mathiasbynens sets identity from the uncommitted `~/.extra` [V].
- **SSH commit signing:** Bitwarden's desktop SSH agent supports signing commits with SSH keys stored in the vault (git ≥ 2.34, OpenSSH ≥ 8.8, `gpg.format ssh`, `user.signingkey`, `commit.gpgsign true`) [V] ([Bitwarden SSH agent](https://bitwarden.com/help/ssh-agent/)). The agent socket for the .dmg install is `/Users/<user>/.bitwarden-ssh-agent.sock`, and for the App Store install it is under `~/Library/Containers/com.bitwarden.desktop/Data/`. Bitwarden is already in the Brewfile as a cask.
- **`user.signingkey` forms** [V: `git help config`, local tests]: a path to the public key, or `key::ssh-ed25519 AAAA…` ("the private key needs to be available via ssh-agent"). A bare `ssh-…` value still works but "this form is deprecated; use the key:: form instead". Verifying signatures (`git log --show-signature`) also needs `gpg.ssh.allowedSignersFile`. See [§5.4](#54-using-the-answers-in-installsh-tested-in-the-sandbox) for a tested setup.

**Which to use when:**

- **Separate macOS user or separate machine per company:** a single `config.local` per account written by the installer is enough.
- **One account working for several clients:** add `includeIf "gitdir:~/code/<client>/"` (or `hasconfig:remote.*.url:git@github.com:<org>/**`) in `config.local`, pointing at `~/.config/git/<client>.inc`.

### 3.10 Interactive prompting options

| Tool | Available before `brew bundle`? | Example | Notes |
|---|---|---|---|
| zsh `read` | yes (builtin) | `read -r "name?Your name: "`, and `read -q "?Continue? "` returns 0 on y | [V] `man zshbuiltins`. The `?prompt` is shown in a script when there is a terminal [V, sandbox]. Default pattern: `read -r "r?Name [$d]: "; name=${r:-$d}`. `read -q` needs a terminal: a pipe gave "not interactive and can't open terminal" [V, local] |
| zsh `vared` | yes (builtin, ZLE) | `email=$GIT_EMAIL; vared -p "Email: " email` | Pre-fills the current value for editing. Works from a script when there is a terminal [V, local test under `script(1)`]. **But typed text is appended to the pre-filled value** (`default` + `bar` → `defaultbar`), so it's a poor "default answer" prompt unless the user deletes first. Prefer `read` with a shown `[default]` |
| zsh `select` | yes | `PROMPT3="> "; select p in personal acme; do [[ -n $p ]] && break; done` | Numbered menu, single choice [V, local test, `man zshmisc`] |
| gum 2.0.2 | no (`brew install gum` first) | `gum choose --header "Profile" personal acme`, `gum choose --no-limit --selected=a,b …`, `gum input --value "$cur" --placeholder …`, `gum confirm && …` | [V] [README](https://github.com/charmbracelet/gum/blob/main/README.md) and option structs (`--no-limit`, `--selected`, `--value`, `--placeholder`, `--header`, `confirm --default`). v2.0.0 had "no UX changes" vs v1 (Bubble Tea v2) [V, release notes]. Nicest multi-select |
| fzf 0.76 | no (it's in this Brewfile) | `printf '%s\n' espanso raycast | fzf --multi` | Multi-select with Tab. Already installed after brew, so usable for "pick optional Stow packages" *after* the Brewfile step |
| whiptail / dialog | no | `brew install newt` (whiptail) / `dialog` | Neither ships with macOS [V: `/usr/bin/dialog`, `/usr/bin/whiptail` absent. Formulae `newt` 0.52.25, `dialog` 1.3-20260721 exist]. Old-style TUI. Not worth it |

**Chicken and egg:** the profile decides which Brewfiles to run, so the first questions must use zsh builtins, or run `brew install gum` right after Homebrew. Builtins are enough for 4–6 questions.

**Saving answers (patterns seen):**

- chezmoi stores them in `~/.config/chezmoi/chezmoi.toml` (the `*Once` functions reuse them).
- yadm uses `yadm config local.class` (stored in the repo's local git config).
- geerlingguy uses a gitignored `config.yml`. thoughtbot uses `~/.laptop.local` / `~/dotfiles-local`. mathiasbynens uses `~/.extra`.
- ryjo1026 lets **env vars override prompts** for headless runs (`CHEZMOI_PROFILE`…). That's useful, but the §5.2 sketch leaves it out for simplicity: for a scripted install you write `profile.env` first. If you add overrides, work out profile-implied settings *after* merging, and make sure empty values can't overwrite required ones (the review found both bugs in revision 1).
- **For this repo:** a sourced shell file `~/.config/dotfiles/profile.env` (outside the repo, so a fresh clone or `git clean` can't lose it, and it can't be committed by accident). Write values with zsh's `${(qq)var}` so they source safely.

### 3.11 Hand-rolled bootstraps that ask questions

- **holman/dotfiles** [V] [`script/bootstrap`](https://github.com/holman/dotfiles/blob/master/script/bootstrap), `setup_gitconfig`. It runs only if `git/gitconfig.local.symlink` doesn't exist, which makes it idempotent:
  ```bash
  user ' - What is your github author name?'
  read -e git_authorname
  user ' - What is your github author email?'
  read -e git_authoremail
  sed -e "s/AUTHORNAME/$git_authorname/g" -e "s/AUTHOREMAIL/$git_authoremail/g" \
      -e "s/GIT_CREDENTIAL_HELPER/$git_credential/g" \
      git/gitconfig.local.symlink.example > git/gitconfig.local.symlink
  ```
  The template is [`git/gitconfig.local.symlink.example`](https://github.com/holman/dotfiles/blob/master/git/gitconfig.local.symlink.example): `[user] name = AUTHORNAME email = AUTHOREMAIL [credential] helper = GIT_CREDENTIAL_HELPER`. Note that the generated file lives *inside* the repo (gitignored). Writing outside the repo is safer.
- **thoughtbot/laptop + dotfiles** [V]: no prompts. Customisation goes in `~/.laptop.local` (sourced at the end of `mac`) and `~/dotfiles-local/*.local`.
- **mathiasbynens/dotfiles** [V] [`.bash_profile`](https://github.com/mathiasbynens/dotfiles/blob/main/.bash_profile) sources `~/.{path,bash_prompt,exports,aliases,functions,extra}`. The README shows `~/.extra` setting `GIT_AUTHOR_NAME/EMAIL` and calling `git config --global` "to prevent people from accidentally committing under my name".
- **yadm bootstraps** (bkono, jcgay, timo-reymann, §3.2) ask "personal or work?" with `select` once, and persist it in `yadm config local.class`.
- **basecamp/omakub** [V] (Ubuntu-only, so a pattern to copy, not a tool to use here). [`install.sh`](https://github.com/basecamp/omakub/blob/HEAD/install.sh) installs gum first (`app-gum.sh`), then sources [`install/first-run-choices.sh`](https://github.com/basecamp/omakub/blob/HEAD/install/first-run-choices.sh) and [`install/identification.sh`](https://github.com/basecamp/omakub/blob/HEAD/install/identification.sh):
  ```bash
  OPTIONAL_APPS=("1password" "Spotify" "Zoom" "Dropbox")
  DEFAULT_OPTIONAL_APPS='1password,Spotify,Zoom'
  export OMAKUB_FIRST_RUN_OPTIONAL_APPS=$(gum choose "${OPTIONAL_APPS[@]}" --no-limit --selected $DEFAULT_OPTIONAL_APPS --height 7 --header "Select optional apps" | tr ' ' '-')
  ...
  export OMAKUB_USER_NAME=$(gum input --placeholder "Enter full name" --value "$SYSTEM_NAME" --prompt "Name> ")
  export OMAKUB_USER_EMAIL=$(gum input --placeholder "Enter email address" --prompt "Email> ")
  ```
  It's the best-known "pick optional apps at install" flow. Note that it exports answers for the rest of the run rather than saving them, so a re-run asks again.
- **warmlogic/dotfiles**: a `--work` flag instead of a prompt (§3.8).

### 3.12 Dotter

**How it works** [V] ([README](https://github.com/SuperCuber/dotter/blob/master/README.md), [wiki](https://github.com/SuperCuber/dotter/wiki); v0.13.5, 2026-07-13, `brew install dotter`):

- A single Rust binary.
- `.dotter/global.toml` defines **packages**. Each package has a `files` map (repo path → target), `variables` and `depends`.
- A per-machine, gitignored `.dotter/local.toml` selects packages (`packages = ["i3"]`). It can `includes = [...]` other files, override file targets, and disable a file by setting it to `""`.
- "Files which have `{{` in them are automatically detected as templates" (Handlebars) and are rendered. Every other file is **symlinked**, so "changes in the source locations are automatically reflected in the target location and vice versa" ([Symbolic links and Templates](https://github.com/SuperCuber/dotter/wiki/2.-Symbolic-links-and-Templates)).
- A cache tracks what was deployed, and `dotter undeploy` removes it.

**Example** (modelled on the wiki's [Packages and local.toml](https://github.com/SuperCuber/dotter/wiki/3.-Packages-and-%60local.toml%60) page):

```toml
# .dotter/global.toml (committed)
[git.files]
"git/config" = "~/.config/git/config"        # contains {{email}} → rendered
[git.variables]
email = "bryanjhickey@gmail.com"

[personal.files]
"macos/dotfiles.daily-journal.plist" = "~/Library/LaunchAgents/dotfiles.daily-journal.plist"

# .dotter/local.toml (gitignored, per machine)
packages = ["zsh", "git", "macos"]
[variables]
email = "me@company.example"
```

**Pros:** closest to the current setup (symlinks by default, package selection per machine) plus light templating where you need it.

**Cons:**
- No prompting: you write `local.toml` by hand, or have `install.sh` write it, which brings back the prompt step anyway.
- Every file needs an entry in `global.toml` (Stow infers this from the directory layout).
- Templated files are copies.
- One more tool.

**Fit / effort:** **Medium.** You'd write a `global.toml` covering about 40 files and drop `stow` from `install.sh`. The rest of `install.sh` stays.

### 3.13 dotdrop

**How it works** [V] ([README](https://github.com/deadc0de6/dotdrop/blob/master/README.md), [config docs](https://github.com/deadc0de6/dotdrop/blob/master/docs/config/config-config.md); v1.18.1, 2026-11-06):

- Python.
- `config.yaml` lists `dotfiles` and `profiles`. Each profile is a set of dotfiles, so "different versions of the same dotfiles can be deployed using different predefined profiles".
- The profile defaults to the **hostname**. Override it with `-p/--profile` or `DOTDROP_PROFILE` ([usage](https://github.com/deadc0de6/dotdrop/blob/master/docs/usage.md)).
- Templating is Jinja2 ([templating](https://github.com/deadc0de6/dotdrop/blob/master/docs/template/templating.md)).
- `link_dotfile_default` is `nolink` by default, so files are **copied** unless set to `absolute`/`relative`.

**Fit:** it has the same profile idea as Dotbot plus templating. But it defaults to copies, defaults to the hostname (wrong for several accounts on one Mac), and adds a Python dependency. Not better than Dotter for this repo.

### 3.14 macOS app preferences (third-party app configs)

The brief includes "which third-party apps/configs apply". Stow only handles **text config files**. App preferences in `~/Library/Preferences/*.plist` need a different approach:

- **Don't symlink preference plists.** mackup's README says: "If you are using Mackup on macOS, link mode will BREAK YOUR PREFERENCES. macOS doesn't support symlinked preferences anymore", and recommends copy mode instead [V] ([lra/mackup README](https://github.com/lra/mackup/blob/HEAD/README.md), 0.11.4). `cfprefsd` caches and rewrites these files.
- **Options, simplest first:**
  1. **Apps with text config in a folder.** Espanso (`~/Library/Application Support/espanso`) and Raycast script commands are already Stow packages here. Profile-gate them as optional packages ([§5](#5-sketch-of-the-recommended-option-a)).
  2. **`defaults write` / `defaults import <domain> <plist>`** from `install.sh` [V: `defaults help` lists `import <domain> <path to plist>` and `export`]. This is what `scripts/set-defaults.sh` does for macOS itself. A profile-gated block can apply per-app settings (`[[ $DOTFILES_PROFILE == personal ]] && defaults import com.example.app prefs/app.plist`). Quit the app first [U: standard advice so the running app doesn't overwrite them].
  3. **The app's own export file.** Raycast `.rayconfig` export/import, VS Code Settings Sync, iTerm2 "load preferences from a custom folder". This repo ships only iTerm2 colour presets and leaves its binary prefs to a one-time UI walkthrough (README line 42) [V].
  4. **mackup in copy mode**, if you want many apps backed up. It's another tool. Its `backup`/`restore` workflow sits outside `install.sh`.
- **Per profile:** company-managed apps (MDM-configured Zoom, Slack…) usually arrive with managed preferences. Leave them alone on work profiles [U].

---

## 4. Ranked options for this repo

### Option A (recommended): Stow plus a first-run answers file plus layered Brewfiles plus `.local` includes

What changes:

- `scripts/profile.sh` asks on the first run and writes `~/.config/dotfiles/profile.env`.
- The Brewfile is split into `Brewfile` and `brew/Brewfile.personal`, plus an optional `~/.config/dotfiles/Brewfile.local`.
- The git identity moves to `~/.config/git/config.local`.
- `~/.ssh/config.local` is seeded if missing.
- `.zshrc` sources `profile.env` (for `OBSIDIAN_VAULT`) and an optional hand-edited `local.zsh`.
- Optional Stow packages are picked from the answers. Personal-only and Homebrew-owner-only LaunchAgents move to their own packages.
- A shared `stow-packages` file replaces the literal `stow` line that `check.sh` and `doctor.sh` parse.
- `install.sh` records what it installed in `~/.config/dotfiles/installed.env` for `doctor.sh`.
- The repo path comes from a `~/.dotfiles` link.

| | |
|---|---|
| Fit | Same tools and mental model. Symlinks stay live-editable. Every per-profile difference lands on an existing mechanism: git `[include]`, ssh `Include`, zsh `source`, separate Brewfiles, the Stow package list. |
| Effort | Low to medium. A new `scripts/profile.sh` (~25 lines) and `stow-packages` (2 arrays). About 40 lines changed in `install.sh`, about 30 in `doctor.sh`, about 10 in `check.sh`. Split the Brewfile. Move two plists into new packages. Edit the git config, the journal plist, `.zshrc`, the `notes.zsh` hint, and the README (lines 10, 11, 116, 165). |
| Cons | Only files whose program supports includes can vary in content. Anything else needs install-time generation (fine for one or two files). Answers change by editing a file, not by a menu. |

### Option B: A plus a private overlay repo per company (rcm / thoughtbot `dotfiles-local` idea)

- A private repo (e.g. `bjh-dev/dotfiles-<company>`) holds `Brewfile`, `git/*.inc`, `ssh/config.local`, `zsh/local.zsh` and extra Stow packages.
- One more question, "Overlay repo URL (blank for none)". `install.sh` clones it to `~/.config/dotfiles/overlay`, runs `stow -d ~/.config/dotfiles/overlay -t ~ <pkgs>`, and adds `overlay/Brewfile` to the Brewfile layers.

| | |
|---|---|
| Fit | Keeps company material versioned without publishing it. |
| Effort | Low on top of A. Worth it only once a company needs more than an email, a few apps and a couple of SSH hosts. |
| Cons | Two repos to keep in step. Overlay files must not duplicate base package files (Stow aborts everything on a conflict). |

### Option C: Replace Stow with Dotter

| | |
|---|---|
| Fit | Per-machine `local.toml` package selection, symlinks by default, Handlebars templates where needed ([§3.12](#312-dotter)). The nearest thing to "Stow with profiles". |
| Effort | Medium: a `global.toml` listing every file, a `local.toml` written by the same prompt step, and `stow` removed from `install.sh`/`check.sh`/`doctor.sh`. |
| When | If you find yourself wanting templated *content* in more than one or two files while keeping symlinks. |

### Option D: Migrate to chezmoi

| | |
|---|---|
| Fit | Best feature match: `promptChoiceOnce`, templated Brewfile, `.chezmoiignore` per profile, password-manager functions, `run_onchange_` scripts. ryjo1026 and gwenwindflower are close templates for a macOS work/personal split. |
| Effort | High: rename every package into chezmoi source naming, port `install.sh` into `.chezmoiscripts`, decide copy vs symlink mode (templates are always copies), relearn the workflow (`chezmoi edit/apply/re-add`). |
| When | Lots of templated files, or secrets injected into config files. |

Not recommended:
- **yadm:** loses package selection.
- **Dotbot, rcm, dotdrop:** replace Stow without adding what's needed here. dotdrop defaults to copies and to the hostname.
- **Nix:** large cost.
- **Ansible:** heavy dependency for a single user.

---

## 5. Sketch of the recommended option (A)

The snippets below were run in a scratchpad sandbox (fake `$HOME`, a cut-down fake repo, real `stow`/`git`, `brew bundle` and `launchctl` stubbed). Changed copies of `check.sh` and `doctor.sh` were run against a full copy of the repo [V]. Nothing was written to the real repo.

### 5.1 Layout

```
Brewfile                      # core dev tools (always)
brew/Brewfile.personal        # Logos, Spotify, WhatsApp, Zotero, Calibre, Audacity, mas CleanMyMac/Things…
stow-packages                 # stow_base=(…) stow_optional=(…) — read by install.sh, check.sh, doctor.sh
scripts/profile.sh            # first-run questions → ~/.config/dotfiles/profile.env
macos/Library/LaunchAgents/dotfiles.xdg-env.plist                      # every account
macos-personal/Library/LaunchAgents/dotfiles.daily-journal.plist       # personal profile only
macos-brew-owner/Library/LaunchAgents/dotfiles.brew-maintenance.plist  # only the account that owns /opt/homebrew
git/.config/git/config        # no [user]/[github]; ends with [include] path = ~/.config/git/config.local

# machine-local, never in the repo:
~/.config/dotfiles/profile.env      # answers (edit to change; delete to be asked again)
~/.config/dotfiles/installed.env    # what the last install.sh run linked/installed (for doctor.sh)
~/.config/dotfiles/Brewfile.local   # optional company apps
~/.config/git/config.local          # identity, signing, includeIf for clients
~/.config/git/allowed_signers       # for verifying SSH-signed commits
~/.ssh/config.local                 # company hosts (already Included)
~/.config/zsh/local.zsh             # optional, hand-edited, sourced by .zshrc
~/.dotfiles -> <wherever the repo was cloned>
```

Moving a plist from `macos` to a new package and re-running `stow` relinks it without a conflict (the reviewer tested this. In my sandbox the new packages linked cleanly too).

### 5.2 The prompt step: `scripts/profile.sh` (tested)

```zsh
# scripts/profile.sh — sourced by install.sh. Asks on the first run only; later
# runs read the saved answers. To change an answer, edit the file (or delete it
# and re-run install.sh to be asked again).
profile_file="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env"
profile_vars=(DOTFILES_PROFILE GIT_NAME GIT_EMAIL GIT_SIGNING_KEY OBSIDIAN_VAULT STOW_EXTRA)

ask() { # ask VAR "Question" [default] — Enter keeps the default
  local reply
  read -r "reply?  $2${3:+ [$3]}: "
  typeset -g "$1=${reply:-$3}"
}

if [[ ! -f $profile_file ]]; then
  [[ -t 0 ]] || { print -u2 "No terminal to ask questions: create $profile_file first."; exit 1 }
  print "First run: a few questions. Answers go to $profile_file."
  until [[ $DOTFILES_PROFILE == (personal|work) ]]; do ask DOTFILES_PROFILE "Profile (personal/work)" personal; done
  ask GIT_NAME "Git author name" "$(id -F)"
  until [[ -n $GIT_EMAIL ]]; do ask GIT_EMAIL "Git author email"; done
  ask GIT_SIGNING_KEY "SSH signing key (.pub path, blank for none)"
  ask OBSIDIAN_VAULT "Obsidian vault path (blank for none)"
  choices=(${stow_optional:#macos-*})   # macos-* packages follow from the answers, not chosen here
  ask STOW_EXTRA "Optional Stow packages, space-separated (from: $choices)" "$choices"
  mkdir -p "${profile_file:h}"
  for v in $profile_vars; do print -r -- "$v=${(qq)${(P)v}}"; done > "$profile_file"
fi
source "$profile_file"
```

Sandbox run [V] (`zsh -n` passes, driven through `script(1)` with typed answers and a fake `HOME`):

```
First run: a few questions. Answers go to …/fh/.config/dotfiles/profile.env.
  Profile (personal/work) [personal]: bogus
  Profile (personal/work) [personal]: work
  Git author name [Bryan Hickey]:
  Git author email:
  Git author email: me@acme.example
  SSH signing key (.pub path, blank for none): ~/.ssh/id_acme.pub
  Obsidian vault path (blank for none):
  Optional Stow packages, space-separated (from: espanso raycast) [espanso raycast]:
```

That run saved:

```zsh
DOTFILES_PROFILE='work'
GIT_NAME='Bryan Hickey'
GIT_EMAIL='me@acme.example'
GIT_SIGNING_KEY='~/.ssh/id_acme.pub'
OBSIDIAN_VAULT=''
STOW_EXTRA='espanso raycast'
```

The prompt was re-run after adding the package list to it (now listing the choices, from `stow-packages`). `profile.sh` must therefore be sourced **after** `stow-packages`. A second run with no terminal read the file and asked nothing. A fresh `HOME` with no terminal printed the message and exited 1 [V].

The `${(qq)…}` quoting gives `'…'` strings that **bash can source too**, so `doctor.sh` could read them. `read -r "var?prompt"` shows its prompt in a script as long as there is a terminal [V, sandbox].

**Deliberately left out, to keep it simple:**
- **A `--reconfigure` menu.** Editing `profile.env` is quicker. If you add one, `select` has no default, and yes/no prompts would need to start from the saved value, so it is more than a flag.
- **Environment-variable overrides** (`DOTFILES_PROFILE=… ./install.sh`). For a scripted install, write `profile.env` first, as the no-terminal message says. ryjo1026 does the env-override version in chezmoi ([§3.1](#31-chezmoi)) if you ever want it.
- **gum.** omakub ([§3.11](#311-hand-rolled-bootstraps-that-ask-questions)) shows the nicer version: install gum first, then `gum choose --no-limit --selected …` for optional apps, and `gum input --value "$name"` for identity. It costs one `brew install gum` before the Brewfile, for looks only.

### 5.3 `stow-packages` (new, shared)

```bash
# Stow packages. Sourced by install.sh (zsh) and by scripts/check.sh and
# scripts/doctor.sh (bash), so keep to plain array assignments.
# shellcheck shell=bash disable=SC2034
stow_base=(zsh git iterm2 macos ssh claude starship)
stow_optional=(espanso raycast macos-personal macos-brew-owner)
```

### 5.4 Using the answers in `install.sh` (tested in the sandbox)

```zsh
cd "${0:A:h}" || exit 1
source scripts/progress.sh
source stow-packages                 # before profile.sh: the prompt lists the optional packages
source scripts/profile.sh            # asks on the first run only

# Stable path for things that can't be templated (LaunchAgents, docs, doctor.sh).
# Only create or replace a link. Never write into a real directory: ln -sfn would nest the link inside it.
if [[ -L $HOME/.dotfiles || ! -e $HOME/.dotfiles ]]; then ln -sfn "$PWD" "$HOME/.dotfiles"
elif [[ ! $HOME/.dotfiles -ef $PWD ]]; then print "  ~/.dotfiles is a real directory, not this repo: leaving it alone."; fi

# … existing "install Homebrew if missing" step …

brew_owner=$(stat -f %Su /opt/homebrew 2>/dev/null)
is_brew_owner=false
[[ -n $brew_owner ]] || { print "  /opt/homebrew is missing: the Homebrew step above failed. Stopping."; exit 1 }
[[ $brew_owner == "$USER" ]] && is_brew_owner=true

# What this run installs, worked out from the answers on every run, so a run
# that only reads profile.env gets the same result as the first, asking run.
brewfiles=(Brewfile)
[[ $DOTFILES_PROFILE == personal ]] && brewfiles+=(brew/Brewfile.personal)
[[ -f ${profile_file:h}/Brewfile.local ]] && brewfiles+=(${profile_file:h}/Brewfile.local)
stow_extra=()
for p in ${=STOW_EXTRA}; do   # a typo here would abort the whole stow command, so keep known names only
  if (( ${stow_optional[(Ie)$p]} )); then stow_extra+=($p); else print "  Ignoring unknown package '$p' in STOW_EXTRA (choices: $stow_optional)."; fi
done
[[ $DOTFILES_PROFILE == personal ]] && stow_extra+=(macos-personal)
$is_brew_owner && stow_extra+=(macos-brew-owner)

if $is_brew_owner; then
  for f in $brewfiles; do brewfile_install "$f" || exit 1; done
else
  print "  /opt/homebrew belongs to $brew_owner: skipping brew bundle for $USER."
  brewfiles=()
fi

# Unlink optional packages this profile doesn't use, unloading their agents first.
# --no-folding matters: without it, stow -D can "refold" ~/Library/LaunchAgents
# (or any directory made with mkdir -p) into a symlink to the repo.
for p in $stow_optional; do
  (( ${stow_extra[(Ie)$p]} )) && continue
  for plist in $p/Library/LaunchAgents/*.plist(N); do
    launchctl bootout "gui/$(id -u)/${plist:t:r}" 2>/dev/null
  done
  stow --no-folding -D --target="$HOME" "$p"
done
# … existing mkdir -p lines …
stow --target="$HOME" $stow_base $stow_extra

# Record what this machine got, for doctor.sh.
installed_stow="$stow_base $stow_extra" installed_brew="$brewfiles"
print -r -- "STOW_PACKAGES=${(qq)installed_stow}
BREWFILES=${(qq)installed_brew}" > "${profile_file:h}/installed.env"

# Git identity: always --file, never --global (that writes through the Stow link into the repo).
gl=$HOME/.config/git/config.local
[[ -n $GIT_NAME ]]  && git config --file "$gl" user.name "$GIT_NAME"
[[ -n $GIT_EMAIL ]] && git config --file "$gl" user.email "$GIT_EMAIL"
if [[ -n $GIT_SIGNING_KEY ]]; then
  git config --file "$gl" gpg.format ssh
  git config --file "$gl" user.signingkey "$GIT_SIGNING_KEY"
  git config --file "$gl" commit.gpgsign true
  git config --file "$gl" gpg.ssh.allowedSignersFile "~/.config/git/allowed_signers"
  [[ -r ${~GIT_SIGNING_KEY} ]] && print -r -- "$GIT_EMAIL $(<${~GIT_SIGNING_KEY})" > "$HOME/.config/git/allowed_signers"
else
  git config --file "$gl" commit.gpgsign false
fi

# SSH: seed the per-machine file once (ssh/.ssh/config already Includes it).
[[ -e $HOME/.ssh/config.local ]] || { cat > "$HOME/.ssh/config.local" <<'EOF2'
# Per-machine SSH hosts. Not in git. Example second GitHub account:
# Host github.com-acme
#   HostName github.com
#   User git
#   IdentityFile ~/.ssh/id_ed25519_acme
#   IdentitiesOnly yes
EOF2
chmod 600 "$HOME/.ssh/config.local"; }
```

Sandbox results [V]. The block above was extracted from this document and run as-is, with `brewfile_install`/`launchctl` stubbed and a cut-down `stow_base=(zsh git macos)`. It created the `~/.dotfiles` link, seeded `~/.ssh/config.local` with mode 600, skipped the empty `GIT_NAME` (only `email` was written), and a re-run exited 0. **Second-review fix:** `STOW_EXTRA` is free text, and one typo (`raycst`) would abort the whole `stow` command (Stow checks every package before linking any). The loop now keeps only names in `stow_optional` and warns about the rest. A test with `STOW_EXTRA='raycst espanso'` printed `Ignoring unknown package 'raycst' …`, linked espanso, and exited 0. With `/opt/homebrew` missing, it now stops with a clear message (exit 1) instead of carrying on as a non-owner. The fake HOME needed `~/.ssh` to exist first, which the real `install.sh` already does (`mkdir -p "$HOME/.ssh"`). All three runs used the same fake `HOME`, each changing `profile.env` between runs:

| Run | Answers | Linked in `~/Library/LaunchAgents` | Brewfiles | Notes |
|---|---|---|---|---|
| 1 | `work`, owner, `STOW_EXTRA='espanso'` | `xdg-env`, `brew-maintenance` | `Brewfile` | daily-journal booted out (stub), never linked |
| 2 | `personal`, owner, `STOW_EXTRA='raycast'` | adds `daily-journal` | `Brewfile brew/Brewfile.personal` | espanso unlinked, raycast linked |
| 3 | `work`, **not** owner | only `xdg-env` | none | `~/Library/LaunchAgents` **stayed a real directory** after both optional agent packages were unstowed. That is exactly the refolding case `--no-folding` prevents |

The git config written in run 1:

```ini
[user]
	name = Test Person
	email = me@acme.example
	signingkey = …/H/.ssh/id_acme.pub
[gpg]
	format = ssh
[commit]
	gpgsign = true
[gpg "ssh"]
	allowedSignersFile = ~/.config/git/allowed_signers
```

With that config, a commit in a test repo verified as `Good "git" signature for me@acme.example with ED25519 key …` [V]. So the `~` in `allowedSignersFile` is expanded, and a `.pub` path works when the private key sits next to it.

Notes on the snippet:

- **Signing-key forms** [V: `git help config`, local test]. `user.signingkey` takes either:
  - a path to a public key, used directly or with the key in ssh-agent, or
  - `key::ssh-ed25519 AAAA…`, where "the private key needs to be available via ssh-agent". The bare `ssh-ed25519 …` form is accepted but deprecated.

  In the sandbox, the `key::` form without an agent failed with `Couldn't find key in agent?` [V]. **With Bitwarden** (keys stay in the vault): use the `key::` form or the `.pub` path, and export `SSH_AUTH_SOCK=$HOME/.bitwarden-ssh-agent.sock` for the .dmg/cask install [V, Bitwarden docs]. Git signs with `ssh-keygen -Y sign`, which finds the agent through `SSH_AUTH_SOCK`, not through `IdentityAgent` in `ssh_config` [U]. The repo's `Host *` block sets `UseKeychain yes`/`AddKeysToAgent yes` and `IdentityFile ~/.ssh/id_ed25519`. Those target Apple's agent and a key file on disk, so a Bitwarden-only setup would override them in `~/.ssh/config.local` [U: not tested with Bitwarden].
- **Turning signing off** sets `commit.gpgsign false` and leaves `gpg.format`/`user.signingkey` behind (harmless).
- **An empty `GIT_NAME`** (e.g. a hand-written `profile.env` missing it) is skipped rather than written as `name =`, which would make commits fail with an empty ident once the tracked `[user]` is gone. The prompt itself won't accept an empty email.
- **Ordering:** work out the Homebrew owner *after* the step that installs Homebrew if it's missing, so a first install on a clean Mac makes this account the owner.

Tracked `git/.config/git/config` ends with:

```ini
[include]
	path = ~/.config/git/config.local   ; machine-local identity; ignored if missing
```

Within one account, client-specific identity goes in `config.local`:

```ini
[includeIf "gitdir:~/code/acme/"]
	path = ~/.config/git/acme.inc
[includeIf "hasconfig:remote.*.url:git@github.com-acme:**"]
	path = ~/.config/git/acme.inc
```

### 5.5 zsh: one source of truth for `OBSIDIAN_VAULT`

Add two lines to `zsh/.config/zsh/.zshrc`, before `source "$ZDOTDIR/notes.zsh"`:

```zsh
[[ -r ${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env ]] && source "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env"
[[ -r $ZDOTDIR/local.zsh ]] && source "$ZDOTDIR/local.zsh"   # optional, hand-edited, never written by install.sh
```

- `notes.zsh`'s `: ${OBSIDIAN_VAULT:=""}` then picks up the saved answer, and editing `profile.env` takes effect in the next shell. No second copy can drift.
- The values are plain shell variables, not exported. `OBSIDIAN_VAULT` is only read by the `obs`/`daily` functions, so that's enough.
- Also change the hint at `notes.zsh:28`. It says to set `OBSIDIAN_VAULT` "in ~/.zshenv", but `~/.zshenv` is a Stow link into the public repo [V], so following the hint today edits the repo. Point it at `profile.env` or `local.zsh`.

### 5.6 `check.sh` and `doctor.sh` (tested against a copy of the repo)

Both scripts currently read the package list with `sed -nE 's/^stow --target="\$HOME" (.*)$/\1/p' install.sh` [V]. A variable stow line breaks that, so:

- **`scripts/check.sh` (CI):**
  - add `scripts/profile.sh` to the `zsh -n` list;
  - replace the `sed` extraction with `source stow-packages` and dry-run `"${stow_base[@]}" "${stow_optional[@]}"`.

  In a copy of the repo with the plists moved, `stow-packages` and `profile.sh` added, and `install.sh` changed, `./scripts/check.sh` printed **"All checks passed."**. That covers shellcheck of the edited bash scripts and the stow dry run of all 11 packages [V].
- **`scripts/doctor.sh`:**
  - source `~/.config/dotfiles/installed.env` and check exactly what this machine got: `STOW_PACKAGES` for the stow dry run, and **each** file in `BREWFILES` for `brew bundle check`. Report "skipped on this account" when `BREWFILES` is empty (not the prefix owner), and "run ./install.sh" when the file is missing.
  - check the LaunchAgents **linked in `~/Library/LaunchAgents`** (`dotfiles.*.plist`, with `shopt -s nullglob`), not every plist in `macos/Library/LaunchAgents`. Otherwise a second account would report `brew-maintenance` as "not loaded".

  The changed copy ran cleanly in the sandbox [V].
- **Minor:**
  - doctor.sh's broken-link fallback pattern `*code/dotfiles/*` can become `*/.dotfiles/*`.
  - With no `installed.env`, the stow dry run gets an empty list. Guard it, or skip that section.

Full diff used in the sandbox (`doctor.sh` excerpt):

```bash
installed="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/installed.env"
STOW_PACKAGES="" BREWFILES=""
# shellcheck source=/dev/null
[[ -f $installed ]] && source "$installed"
read -r -a packages <<<"$STOW_PACKAGES"
read -r -a brewfiles <<<"$BREWFILES"

echo "Homebrew"
if [[ ! -f $installed ]]; then
  bad "no $installed (run ./install.sh)"
elif [[ ${#brewfiles[@]} -eq 0 ]]; then
  ok "skipped on this account (another user owns the Homebrew prefix)"
fi
for f in "${brewfiles[@]}"; do
  if out=$(brew bundle check --file="$f" --verbose 2>&1); then ok "$f satisfied"
  else bad "$f has missing items (brew bundle install --file=$f)"; grep -E 'needs to be installed' <<<"$out" | detail; fi
done
```

### 5.7 Repo location

- `install.sh` already finds its own location (`cd "${0:A:h}"`). Inside scripts, keep deriving the path (`${0:A:h:h}` for `scripts/*`).
- **LaunchAgents:** Stow can't template, and launchd doesn't expand variables in `ProgramArguments`, which is handed to `execvp(3)` verbatim [V, `man launchd.plist`, which mentions no expansion except opt-in `EnableGlobbing`]. The current plist already works around `$HOME` by running `/bin/zsh -c`, so changing `"$HOME/code/dotfiles/scripts/journal.sh"` to `"$HOME/.dotfiles/scripts/journal.sh"` plus the `~/.dotfiles` link is enough.
- **Alternative, if you'd rather not have the link:** keep a `*.plist.in` in the package (excluded from linking with `.stow-local-ignore`). `install.sh` renders it with `sed "s|@DOTFILES@|$PWD|g" … > ~/Library/LaunchAgents/…plist`.
- **README:** lines 10, 11 and 165 say `~/code/dotfiles`, and line 116 quotes the literal `stow` line [V]. Update both.

### 5.8 Second macOS account: `brew as-brew-user bundle` instead of skipping

Homebrew's Installation docs give a recipe for running `brew bundle` as the prefix owner from another account [V] ([Installation.md](https://github.com/Homebrew/brew/blob/HEAD/docs/Installation.md)):

```sh
HOMEBREW_SUDO_THROUGH_SUDO_USER=1 brew as-brew-user bundle \
  --file="$(realpath Brewfile)"
```

Caveats, all from the same page:
- It switches accounts through `sudo`, so the calling account must be an admin, or sudoers must allow it.
- Cask installs run their own `sudo` calls "as the selected account". `HOMEBREW_SUDO_THROUGH_SUDO_USER=1` plus a matching sudoers policy is needed for those to authenticate.
- "The owner must have access to the working directory and any files used by the command". A Brewfile inside the second user's home is usually not readable by the owner, so copy it somewhere both accounts can read first (e.g. `/Users/Shared`).

**Recommendation:** on a company account, **skip by default** (the sketch above). Run `as-brew-user` by hand only when that account really needs extra packages. Often the simpler answer is to install them from the owner account into the shared prefix.

---

## 6. Gotchas

1. **Stow cannot template** [V, manual]. Per-profile content needs the program's own include (git `[include]`/`includeIf`, ssh `Include`, zsh `source`) or a file generated by `install.sh`. Profile overlay packages **must not contain a file another package provides**, or Stow aborts *all* operations in that command [V, local test].
2. **`stow -D` can refold directories into repo symlinks** [V, local test].
   - What happened: with `L/` made by `mkdir`, `stow macos` linked one plist into it, then `stow -D macos-personal` ran on a package that **had never been stowed** but also contains `L/`. Afterwards `L -> ../repo/macos/L`.
   - The same sequence with `stow --no-folding -D` left `L` a real directory, and so did a repo-root `.stowrc` containing `--no-folding` [V].
   - Why it matters here: on a fresh work account `~/Library/LaunchAgents` may hold only `macos`'s links. Refolding would make it a link into the **public** repo, and any app that later installs a login agent would write its plist into the working tree.
   - The existing `mkdir -p` trick stops folding on *stow*, not refolding on *unstow*.
   - Fix: pass `--no-folding` to every `stow -D` (as in the sketch).
   - A `.stowrc` makes `--no-folding` apply to *every* stow call. That also changes how new subdirectories of other packages get linked (real directories instead of directory links, e.g. under `~/.claude/skills/`) [U: effect on existing folded links not tested]. So the narrower per-call flag is the safer change.
   - `stow -D` exits 0 even for a package that was never stowed [V], so the exit code tells you nothing about this.
3. **`git config --global` writes into the repo** because `~/.config/git/config` is a Stow symlink [V, local test]. Always use `--file ~/.config/git/config.local`. A relative include path resolves next to the symlink, not in the repo [V, local test]. Absolute `~/…` is clearer anyway. The same trap applies to anything that "saves settings" into a stowed file (see the `notes.zsh` hint in [§5.5](#55-zsh-one-source-of-truth-for-obsidian_vault)).
4. **LaunchAgents:**
   - `ProgramArguments` is passed to `execvp(3)` with no `$HOME`/`~` expansion. Use `/bin/zsh -c '…$HOME…'` as the repo does [V, `man launchd.plist`]. `StandardOutPath` has no documented expansion either, so the current `/tmp/dotfiles.daily-journal.log` is a literal path.
   - On **two macOS accounts on one Mac**, that fixed `/tmp/...log` is created by whichever user runs first. `/tmp` is sticky, so the other user's agent probably can't write it [U: not tested]. Redirect inside the `zsh -c` command to `$HOME/Library/Logs/…` instead (as `brew-maintenance` already does with `$HOME/.brew_maintenance.log`).
   - `man launchd` lists `~/Library/LaunchAgents` as "Per-user agents provided by the user" [V]. Anything linked there is loaded at login whether or not `install.sh` bootstraps it.
     - To turn an agent off for a profile, **don't link it** (separate Stow package, as in the sketch), and `launchctl bootout` it before unlinking. Otherwise it keeps running until logout.
     - jcgay/dotfiles gates only `bootstrap` for its work agent, while the plist stays linked for every class [V, reviewer's reading of the repo]. That's the half-measure to avoid.
5. **Several macOS accounts and Homebrew** [V, [Installation docs](https://github.com/Homebrew/brew/blob/HEAD/docs/Installation.md) and [Support Tiers](https://github.com/Homebrew/brew/blob/HEAD/docs/Support-Tiers.md), local `brew as-brew-user --help`]:
   - `/opt/homebrew` has **one owner**. "A dedicated account can manage Homebrew while other accounts read and execute its installed software". "User services, caches and personal configuration belong to the managing account".
   - Other accounts can run `brew as-brew-user …` with sudo/sudoers set up ([§5.8](#58-second-macos-account-brew-as-brew-user-bundle-instead-of-skipping)).
   - "Homebrew provides no security guarantees for installations where users with write permissions to the Homebrew prefix are considered untrusted". That matters if a company's account shares a prefix with personal.
   - A custom per-user prefix must be ≤ 13 bytes on Apple Silicon (e.g. `/opt/brew`), and "support for custom prefixes is new and may not yet be fully stable". Not practical per account.
   - **Implications:**
     - `install.sh` checks ownership and skips `brew bundle` for non-owners.
     - The `brew-maintenance` agent is linked only for the owner (`macos-brew-owner` package), otherwise the second account's 9am `brew upgrade` fails.
     - Casks install to the shared `/Applications`, so one account's personal apps are visible to the other.
   - A group-writable prefix is a common workaround with reported side effects (e.g. zsh `compinit` dropping "insecure" Homebrew completion dirs) [U: secondary source [renuo.ch blog](https://www.renuo.ch/blog/homebrew-multi-user)].
   - Company-managed Macs may have Homebrew pre-provisioned via the `.pkg` with `HOMEBREW_PKG_USER` [V].
6. **Brewfile env vars are scrubbed** [V, local tests]. Only `HOMEBREW_*` plus a short allowlist reaches a Brewfile's `ENV`. The allowlist includes `HOME`, `USER`, `PATH`, `SHELL`, `TERM`, `TMPDIR`, `SSH_AUTH_SOCK`, `LOGNAME`, `PWD`, **`CI` and `GITHUB_ACTIONS`**, which is why `ENV['CI']` works for bendrucker and crispgm. `DOTFILES_PROFILE` and `FOO` did not get through. If you ever use Ruby conditionals, name the variable `HOMEBREW_DOTFILES_PROFILE` or key on `ENV["USER"]`. Separate files avoid the question entirely.
7. **mas** [V, [mas README](https://github.com/mas-cli/mas/blob/main/README.md), v7.0.0]:
   - `get`, `install`, `update` "require an Apple Account signed in to the App Store". Paid apps can't be bought via mas. Touch ID or a password may be needed per app. There's no `signin` command.
   - **`get`, `install`, `lucky`, `update` and `uninstall` "require root privileges"**: mas asks for the macOS password and pipes it to `sudo`. A **non-admin** company account can't install the `mas` apps at all.
   - Each macOS account has its own App Store sign-in.
   - **Keep `mas` lines in `Brewfile.personal` only**, and tell the user to sign in to the App Store before the first personal run (warmlogic's README says the same [V]). `brew bundle check` reports mas apps missing until then.
8. **Secrets.** The repo is public [V], so keep these in machine-local files or a password manager: work emails if you'd rather not publish them, client hostnames, bastion IPs, tokens and private keys.
   - **Bitwarden** (already installed): its SSH agent plus SSH commit signing [V], and `bw get` for tokens (needs `brew "bitwarden-cli"`).
   - **1Password:** `op inject -i config.yml.tpl -o config.yml` with `op://vault/item/field` references [V, [1Password docs](https://www.1password.dev/cli/secrets-config-files/)].
   - **chezmoi:** its password-manager template functions [V].
   - `.gitignore` already guards `*.key`, `id_ed25519`, `**/.env` and `ssh/.ssh/config.local`. The answers file lives outside the repo, so it can't be committed.
9. **Prompts need a terminal.** `read`/`select`/`vared` misbehave when piped (`curl | zsh`), and `read -q` without a terminal printed "not interactive and can't open terminal" [V]. The sketch checks `[[ -t 0 ]]` and exits with a clear message [V, sandbox]. Avoid `vared` for "default answers": it pre-fills the buffer and **typed text is appended to it**. In a test, typing `bar` over a default of `default` gave `defaultbar` [V, sandbox]. The reviewer hit the same with `work` + `acme` → `workacme`. The `[default]` plus `${reply:-$default}` pattern doesn't have this problem.
10. **Hostname is not a profile key** for several macOS users on one Mac, and `scripts/set-hostname.sh` rewrites it. Use the explicit answer (or `$USER`) rather than rcm `host-*`, yadm `##hostname` or dotdrop's hostname-default profile.
11. **Idempotent re-runs:**
    - Profile-implied packages and Brewfiles are worked out from the answers on **every** run, not inside the prompt, so file-only runs behave the same [V, sandbox runs 1–3].
    - `git config --file` overwrites keys.
    - Seed `ssh/config.local` only if it's missing.
    - `ln -sfn "$PWD" ~/.dotfiles` creates the link *inside* `~/.dotfiles` if that is a real directory [V, local test]. Only (re)link when it's a link or absent.
12. **`git` version for new `includeIf` keywords:** `worktree:` needs git 2.56, `hasconfig:remote.*.url:` needs 2.36 [V, RelNotes]. Homebrew's git (in this Brewfile) is current. Apple's `/usr/bin/git` may lag [U: Apple's bundled version not checked].
13. **gum/fzf aren't there before Homebrew.** The first-run questions use zsh's `read`. omakub installs gum before asking for the same reason [V].
14. **Variable name clash:** `install.sh` already uses `base=claude/settings.base.json`, so the sketch uses `stow_base` [reviewer, tested].

---

## 7. Versions checked on 2026-12-19

| Tool | Version | Source |
|---|---|---|
| chezmoi | v2.75.0 (2026-12-09) | GitHub releases API, twpayne/chezmoi |
| yadm | 3.5.0 | tags, yadm-dev/yadm |
| Dotbot | v1.24.0 (2025-11-29) | releases API |
| rcm | v1.3.6 | tags, thoughtbot/rcm |
| Dotter | v0.13.5 (2026-07-13) | releases API, SuperCuber/dotter |
| dotdrop | v1.18.1 (2026-11-06) | releases API, deadc0de6/dotdrop |
| mackup | 0.11.4 (2026-12-03) | releases API, lra/mackup |
| GNU Stow | 2.4.1 (2024-09-08) | manual, local `stow --version` |
| gum | v2.0.2 (2026-09-24) | releases API, `brew info gum` |
| Homebrew | 7.0.21 | local `brew --version` |
| mas | v7.0.0 | releases API |
| git | 2.56.1 | local |
| zsh | 5.9 | local |
| fzf | 0.76.0 | local |
| home-manager | `release-26.11` referenced in docs | standalone flake docs |

### Sources (all accessed 2026-12-19)

**chezmoi**
- https://www.chezmoi.io/user-guide/setup/
- https://www.chezmoi.io/user-guide/manage-machine-to-machine-differences/
- https://www.chezmoi.io/reference/templates/init-functions/promptChoiceOnce/
- https://www.chezmoi.io/reference/commands/init/
- https://www.chezmoi.io/reference/target-types/
- https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/reference/source-state-attributes.md
- https://www.chezmoi.io/user-guide/password-managers/bitwarden/

**chezmoi repos**
- https://github.com/twpayne/dotfiles/blob/master/home/.chezmoi.toml.tmpl
- https://github.com/ryjo1026/dotfiles (`.chezmoi.toml.tmpl`, `dot_Brewfile.tmpl`, `.chezmoiscripts/run_after_brew-bundle.sh.tmpl`, `.chezmoiignore`)
- https://github.com/gwenwindflower/dotfiles (`.chezmoi.toml.tmpl`, `.chezmoidata/packages.yaml`, `.chezmoiscripts/run_once_10-install-homebrew-packages.sh.tmpl`)
- https://rednafi.com/misc/chezmoi/

**yadm**
- https://yadm.io/docs/alternates
- https://yadm.io/docs/templates
- https://github.com/yadm-dev/yadm/blob/master/yadm.1
- https://github.com/bkono/yadm-dotfiles
- https://github.com/jcgay/dotfiles
- https://github.com/timo-reymann/dotfiles

**Stow**
- https://www.gnu.org/software/stow/manual/stow.html
- https://github.com/rdrachmanto/dotfiles/blob/HEAD/deploy
- https://github.com/drjole/arch/blob/HEAD/install.sh

**Dotbot**
- https://github.com/anishathalye/dotbot/blob/master/README.md
- https://github.com/anishathalye/dotbot/wiki/Tips-and-Tricks

**rcm and thoughtbot**
- https://github.com/thoughtbot/rcm/blob/main/man/rcup.1
- https://github.com/thoughtbot/rcm/blob/main/man/rcrc.5
- https://github.com/thoughtbot/rcm/blob/main/man/rcm.7.mustache
- https://github.com/thoughtbot/dotfiles (`rcrc`, `gitconfig`, `zshrc`, `README.md`)
- https://github.com/thoughtbot/laptop (`mac`, `README.md`)

**Dotter**
- https://github.com/SuperCuber/dotter
- https://github.com/SuperCuber/dotter/wiki (Symbolic-links-and-Templates, Packages-and-`local.toml`)

**dotdrop**
- https://github.com/deadc0de6/dotdrop (README, `docs/config/config-config.md`, `docs/usage.md`, `docs/template/templating.md`)

**omakub**
- https://github.com/basecamp/omakub (`install.sh`, `install/first-run-choices.sh`, `install/identification.sh`)

**mackup**
- https://github.com/lra/mackup/blob/HEAD/README.md

**Nix**
- https://github.com/nix-community/home-manager/blob/master/docs/manual/nix-flakes/standalone.md
- https://github.com/nix-darwin/nix-darwin (README, `modules/homebrew.nix`)
- https://github.com/nix-community/home-manager/blob/master/modules/programs/git.nix

**Ansible**
- https://github.com/geerlingguy/mac-dev-playbook

**Homebrew**
- https://github.com/Homebrew/brew/blob/HEAD/Library/Homebrew/bundle/brewfile.rb
- https://github.com/Homebrew/brew/blob/HEAD/Library/Homebrew/bundle/dsl.rb
- https://github.com/Homebrew/brew/blob/HEAD/docs/Installation.md
- https://github.com/Homebrew/brew/blob/HEAD/docs/Support-Tiers.md

**Brewfile repos**
- https://github.com/warmlogic/dotfiles
- https://github.com/hoppsen/macos-setup
- https://github.com/bendrucker/dotfiles
- https://github.com/JoshQuaintance/dotfiles
- https://github.com/crispgm/dotfiles

**Git**
- https://git-scm.com/docs/git-config (and local `git help config` for `user.signingKey`, `key::`)
- git RelNotes 2.13.0, 2.36.0 and 2.56.0 in https://github.com/git/git/tree/master/Documentation/RelNotes

**Prompting**
- https://github.com/charmbracelet/gum (README, `choose/`, `input/`, `confirm/options.go`, v2.0.0 release notes)
- zsh: `man zshbuiltins`, `zshzle`, `zshmisc` (local 5.9)

**Hand-rolled bootstraps**
- https://github.com/holman/dotfiles (`script/bootstrap`, `git/gitconfig.local.symlink.example`)
- https://github.com/mathiasbynens/dotfiles (`.bash_profile`, `README.md`)

**Secrets, apps and macOS**
- https://github.com/mas-cli/mas/blob/main/README.md
- https://bitwarden.com/help/ssh-agent/
- https://www.1password.dev/cli/secrets-config-files/
- macOS: `man launchd`, `man launchd.plist`, `defaults help` (local)

**Secondary, unverified**
- https://www.renuo.ch/blog/homebrew-multi-user

---

## 8. Changes in revision 2

Made in response to the independent review (`review-1.md`).

**Required fixes**

1. **`stow -D` safety.** Revision 1 said unstowing every unselected package each run was safe. **That was wrong.** I reproduced the refolding in a sandbox, and confirmed `--no-folding` (and a `.stowrc`) prevents it. The sketch now uses `stow --no-folding -D`, and §3.3 and §6.2 explain why.
2. **Sketch bugs:**
   - Replaced the `vared`/`select`/`read -q` prompt flow with a ~25-line `read` + `[default]` version. This fixes the `workacme` concatenation.
   - Profile-implied packages (`macos-personal`, `macos-brew-owner`) and Brewfile layers are now worked out after loading, on every run.
   - Git identity writes are guarded against empty values.
   - `local.zsh` is no longer generated. `.zshrc` sources `profile.env` directly, so `OBSIDIAN_VAULT` has one source of truth.
   - Removed the inaccurate `--reconfigure` "pre-filled" claim. Edit or delete `profile.env` instead.
   - The whole flow was run in a sandbox (three profile/owner combinations plus the no-terminal paths).
3. **`check.sh`/`doctor.sh`.**
   - Added the shared `stow-packages` file and `installed.env`.
   - Changed copies of both scripts were tested against a copy of the repo: `check.sh` passes, `doctor.sh` checks each Brewfile layer and only the linked agents.
   - **brew-maintenance is now actually gated** by moving it into a `macos-brew-owner` package that is linked only when `stat -f %Su /opt/homebrew` is `$USER`.
4. **Homebrew and mas.** Added the `brew as-brew-user bundle` recipe and its caveats (§5.8), and mas's root requirement (§6.7).
5. **Signing.** `user.signingkey` now shows the path or `key::` form, plus `gpg.ssh.allowedSignersFile`. Verified with a real signed commit, and the `key::`-without-agent failure. Added Bitwarden `SSH_AUTH_SOCK` notes.
6. **Survey.** Added Dotter (§3.12, now option C), dotdrop (§3.13), omakub (§3.11) and macOS app preferences (§3.14).

**Minor fixes**
- The CI/`GITHUB_ACTIONS` env allowlist, re-verified.
- The safer `~/.dotfiles` link guard.
- [U]→[V] for chezmoi `create_`, the launchd per-user agents dir and `ln` nesting.
- rcm precedence is now cited from `rcm.7`.
- Dropped the committed `Brewfile.<company>` (company material stays local or in an overlay).
- The `stow_base` rename.
- The README line-116 note.
- The `notes.zsh:28` hint.

**Where I differ from the review, with evidence**

- **The review's item 37 says iTerm2 uses "load from folder… as the repo does".** The repo doesn't. README line 42 says iTerm2's binary prefs are "deliberately" not versioned, and only the colour presets are stowed [V]. §3.14 says so.
- **The review suggested a `.stowrc` as an equal alternative to the per-call flag.** It works [V], but it changes folding for *every* package on *every* stow call, not just unstow, so existing setups would link differently. I recommend the per-call `--no-folding` on `-D`, and mention `.stowrc` with that caveat.
- **On item 22 (keep the literal `stow` line, or change check.sh/doctor.sh):** I changed the scripts rather than keep a literal line. A literal base line plus a second variable line would still be parsed (`sed` prints both, and `read` takes only the first), but that relies on line order and silently skips the optional packages in CI. The shared file is clearer, and CI then dry-runs all 11 packages.

**Second review (`review-2.md`)**
- `STOW_EXTRA` is now checked against `stow_optional`. Unknown names are skipped with a warning, because a typo would abort the whole stow command. The prompt lists the choices.
- There's now a clear stop when `/opt/homebrew` is missing.
- Dropped the "earlier draft" caveat. The sketch blocks were re-extracted from this document and re-run in the sandbox.
