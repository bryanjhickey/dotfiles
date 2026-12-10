# Versioning global Claude Code config in this stow repo

Researched 2026-12-10 against Claude Code **2.1.332** (`claude --version`). The local changelog cache at `~/.claude/cache/changelog.md` runs to 2.1.334.

Abbreviations used below:
- **[mem]** https://code.claude.com/docs/en/memory
- **[dir]** https://code.claude.com/docs/en/claude-directory
- **[set]** https://code.claude.com/docs/en/settings
- **[ref]** https://code.claude.com/docs/en/settings-reference
- **[perm]** https://code.claude.com/docs/en/permissions
- **[env]** https://code.claude.com/docs/en/env-vars
- **[pl-install]** https://code.claude.com/docs/en/plugins/install
- **[pl-cli]** https://code.claude.com/docs/en/plugins/cli-reference
- **[pl-load]** https://code.claude.com/docs/en/plugins/loading
- **CL x.y.z** is an entry under that version heading in `~/.claude/cache/changelog.md`.
- **#N** is an issue at `github.com/anthropics/claude-code/issues/N`.
- **$R** is the test sandbox: a throwaway directory in a Claude Code session scratchpad.

## Summary and recommendation

1. **Both designs for hand-written global instructions load cleanly.** Tested (see Confidence): no approval dialog and no duplicate in either.
   - **(a)** Stow a file into `~/.claude/rules/`, e.g. `claude/.claude/rules/personal.md`. User-level rules load at session start in every project without any import [mem] [dir].
   - **(b)** The proposal: a local `~/.claude/CLAUDE.md` containing `@~/.claude/<file>.md`, where the file is stowed. This works even if the file is named `AGENTS.md`, because an imported AGENTS.md is deduplicated and loads once, as User.
   - Preferring (a) is about simplicity (no import line to keep alive), not correctness. Either way `~/.claude/CLAUDE.md` stays free for Claude, `/memory` and quick local edits.
2. **Why still avoid the name `AGENTS.md` inside `~/.claude`.** Claude Code has no user-level AGENTS.md. It only reads AGENTS.md as *project* instructions, walking up from the working directory [mem]. `~` is an ancestor of every repo under it, so `~/.claude/AGENTS.md` matches the "`.claude/AGENTS.md` in a directory above" rule.
   - If nothing imports it (the import line gets removed, or CLAUDE.md is deleted or regenerated), it silently loads as **Project** instructions in every repo under `~` that has no CLAUDE.md of its own. This was tested; see Q2.
   - Another name, or the `rules/` route, guards against that fallback.
   - Double-loading is *not* the risk. The docs say an `@AGENTS.md` import never causes a second read, and the reviewer's test confirmed it. #102369 is a different setup, where CLAUDE.md is a *symlink* to `~/AGENTS.md`.
3. **Note: a real local `~/.claude/CLAUDE.md` existed at research time** holding global preferences. Those have since moved to the stowed `~/.claude/rules/global.md`; the local file is now a stub for machine-only notes.
4. **Make sure `~/.claude` (and `~/.claude/skills`) exist before stowing.** Otherwise, on a fresh machine stow can turn `~/.claude` into a single symlink into the repo. All runtime state (`history.jsonl`, `projects/`, transcripts) would then land in the repo. This is GNU stow behaviour (`man stow`; stow 2.4.1 is installed).
   - `install.sh` already avoids folding this way: it runs `mkdir -p` for each target dir right before `stow` (lines 89–96). Add `mkdir -p "$HOME/.claude/skills"` there rather than switching to `--no-folding`.
   - `skills/` needs per-entry links, because Claude writes into `skills/synced/` and `skills/.trash/` [dir].
   - `~/.claude/rules/` doesn't exist on a fresh machine either, so stow may fold `rules/` into a directory symlink. That is probably harmless, since Claude doesn't write there; a `mkdir -p "$HOME/.claude/rules"` avoids it.
   - Don't confuse the new stow package (`claude/`, containing `.claude/…`) with the repo-root `.claude/`. The root one is this repo's *project* config, not a stow package.
5. **Plugins: the CLI approach is sound.** Tested in a sandbox: `claude plugin marketplace add` and `claude plugin install` run without prompts, are idempotent, and exit 0 on re-run. Avoid `claude plugin enable` in scripts: it exits 1 when the plugin is already enabled.
   - Declaring `extraKnownMarketplaces` + `enabledPlugins` in user settings also makes Claude fetch them in the background after a session starts [pl-load]. That fetch happens later and is less deterministic.
6. **settings.json: versioning via a stow symlink works mechanically.** In a test, Claude wrote through a single-hop symlink and kept the link.
   - The cost is churn. Claude rewrites the file for `/model`, `/effort`, `/config`, the `/memory` toggle and plugin commands, and it reorders keys (seen in the test).
   - Multi-hop symlink chains are still buggy (#78162, open).
   - There is no user-level include or layering mechanism, so any versioning option means choosing between churn and copying.

## Q1. What Claude Code reads and writes under `~/.claude`

**Reads as user config.** Sources: [dir] "~/.claude/" section and file table.

| Path | When read |
|---|---|
| `CLAUDE.md` | Session start |
| `settings.json` | Session start, hot-reloaded |
| `keybindings.json` | Hot-reloaded |
| `themes/` | |
| `rules/` | Unconditional rules at session start; `paths:` rules on demand |
| `skills/` | |
| `commands/` | |
| `output-styles/` | Startup only |
| `agents/` | |
| `workflows/` | |
| `agent-memory/` | |
| `projects/<project>/memory/MEMORY.md` | Auto memory; first 200 lines or 25KB |
| `plugins/` | Managed by `claude plugin` |

- `~/.claude.json`, which sits outside the dir, holds account details, project trust, personal MCP servers and UI toggles [dir].
- The status line is not a file convention. It is the `statusLine` key in settings.json, which here points at `bash ~/.claude/statusline/statusline.sh` (local file).
- Hooks are the `hooks` key in settings.json [dir].
- `~/.claude/settings.local.json` is **not** a documented user scope. The documented local scope is `.claude/settings.local.json` per project [set], and a user-scope version is an open feature request (#106965). Inference, not tested: the existing `~/.claude/settings.local.json` probably only applies as "project local" when a session starts in `~`.
- `~/.claude/mcp.json` (present locally) is not a documented file. Personal MCP servers belong in `~/.claude.json` [dir].

**What Claude writes, and when:**

| File | Written when | Source |
|---|---|---|
| `~/.claude/settings.json` | You save a user setting (theme etc.), change something in `/config`, set a default with `/model` or with some `/effort` picks | [set] |
| `~/.claude/settings.json` (`autoMemoryEnabled`) | The `/memory` auto-memory toggle | [mem] |
| `~/.claude/settings.json` (`enabledPlugins`, `extraKnownMarketplaces`) | `claude plugin install/enable/disable` and `marketplace add`; also the `/plugin` marketplace auto-update toggle (`autoUpdate`) | [pl-install] [pl-load]; observed in test (Q4) |
| `.claude/settings.local.json` in the **repo**, not `~/.claude` | Permission prompt "Yes, and don't ask again" | [perm] [set] |
| `~/.claude.json` | Global config options in `/config`, trusting a folder; older copies go to `~/.claude/backups/` | [dir] |
| `~/.claude/projects/<project>/memory/` | Auto memory ("Saved N memories"); can be moved with `autoMemoryDirectory` | [mem] |
| `~/.claude/CLAUDE.md` | Only when you open it via `/memory` (creating it if missing) or ask Claude to edit it. `/init` writes project CLAUDE.md, not the user one | [mem] |
| Runtime state | `history.jsonl`, `projects/*.jsonl`, `file-history/`, `paste-cache/`, `plans/`, `tasks/`, `session-env/`, `shell-snapshots/`, `debug/`, `cache/`, `backups/`, `plugins/` contents, `skills/synced/`, `skills/.trash/` | [dir] "Application data" |

If settings.json is read-only, saved choices apply only to the current session [set] "If you can't write to that file…".

## Q2. Does Claude Code read AGENTS.md natively?

- **Project level: yes, since v2.1.277** (CL 2.1.277: "in a project with no CLAUDE.md, Claude Code reads AGENTS.md instead"). It is implemented as built-in plugin `cc-plugin-agents-md@builtin` [mem].
  - The default `claude-md-or-agents-md` reads `AGENTS.md` and `.claude/AGENTS.md` in the cwd and every ancestor, but only when no `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` exists on that path.
  - `~/.claude/CLAUDE.md` does **not** count for that check.
  - `/config` → "Project instructions" offers four values: `claude-md-or-agents-md`, `claude-md-and-agents-md`, `claude-md`, `managed-only`. The same values can be set via `pluginConfigs["cc-plugin-agents-md@builtin"].options.instructionFiles`, read from user, `--settings` or managed settings only [mem].
- **User level: no.**
  - [mem] lists only `~/.claude/CLAUDE.md` as user instructions.
  - #95795 (open, "Add global AGENTS.md configuration support") says "The agents-md plugin only works at project scope."
  - `AGENTS.local.md`, `AGENTS.override.md` and `.agents/` are explicitly "Not read" [mem].
- **The ancestor-walk side effect** (affects the proposal):
  - Because the walk includes `~`, both `~/AGENTS.md` and `~/.claude/AGENTS.md` count as *project* AGENTS.md for repos under `~` that have no CLAUDE.md.
  - Reviewer test (throwaway HOME outside the scratchpad, 2.1.332):
    - An **un-imported** `~/.claude/AGENTS.md` loaded as **Project** in a directory without CLAUDE.md. The debug line was `no CLAUDE.md found; AGENTS.md loaded: …/home/.claude/AGENTS.md`.
    - It did not load in a directory that has a CLAUDE.md.
    - When `~/.claude/CLAUDE.md` imports it, it loads once, as User, with no Project duplicate.
  - My earlier run inside the scratchpad only showed the path being checked: `$.fs.ancestors (cc-plugin-agents-md): AGENTS.md, .claude/AGENTS.md found 0 of 9 directories`.
  - #102369 (open) is a different case: `~/.claude/CLAUDE.md` is a **symlink** to `~/AGENTS.md`, and the content loads twice. It does not apply to an import.
- **Officially recommended bridge:** put an `@AGENTS.md` import in a CLAUDE.md next to the file, with Claude-specific lines below it. A `CLAUDE.md -> AGENTS.md` symlink also works [mem] "Share one file with other coding tools".
  - Docs say the import "never makes Claude read AGENTS.md twice, whichever Project instructions value you use". That covers the same-directory case. The cross-scope home case in #102369 is a separate, open bug.

## Q3. `@` import semantics

From [mem] "Import additional files":
- Relative and absolute paths are both allowed. Relative paths resolve against **the file containing the import**, not the cwd.
- Recursion is limited to **four hops**.
- Spaces need backslash escapes. Quoted paths aren't imported. Imports inside code spans and fences are ignored.
- `@~/...` is supported. The docs' own example is `@~/.claude/my-project-instructions.md`.

Approval:
- An import in a **project** memory file that resolves outside the working directory triggers a one-time approval dialog. Declining disables it permanently for the project.
- Imports in **user-scope** files (`~/.claude/CLAUDE.md`, `~/.claude/rules/`) load **without** the dialog.
- Exception: Cowork desktop sessions skip user-scope imports that resolve outside the session's working directory [mem].

Symlinks:
- Symlinked targets are read. `CLAUDE.md` and rules symlinks are followed except to network paths [mem] "Share rules across projects with symlinks".
- Open bug #98011: a symlinked memory or rules file is realpath-resolved *before* imports expand. Relative imports inside it therefore resolve against the **symlink target's directory** (the dotfiles repo), not `~/.claude`.
  - The reviewer confirmed this both inside a stowed rule and inside a stowed file imported by a local CLAUDE.md.
  - For this repo it is harmless, even convenient, because sibling files sit together in the stow package.
  - Practical rule: use relative imports for siblings in the repo, and `@~/` for anything that must resolve under `~/.claude`.
- A symlinked *imported* file loads, and `/context` lists it under its link path (reviewer test).
- In Cowork sessions, a `~/.claude/CLAUDE.md` that is itself a symlink is skipped [mem]. That is a reason to keep `~/.claude/CLAUDE.md` a real file if you use Cowork.

## Q4. Symlinks (stow) and writes

**Reading through symlinks works.**
- CL 1.0.61 "Fixed resolution of settings files paths that are symlinks".
- CL 2.1.139 fixed hot-reload of a symlinked `~/.claude/settings.json`.
- Locally, 60+ entries in `~/.claude/skills/` are symlinks into `~/.agents/skills/`, and they appear in this session's skill list.

**settings.json writes go through the symlink and keep it (empirical).** Test:
```
mkdir -p $R/cfg $R/dot; echo '{ "effortLevel": "high" }' > $R/dot/settings.json
ln -s $R/dot/settings.json $R/cfg/settings.json
CLAUDE_CONFIG_DIR=$R/cfg claude plugin marketplace add mattpocock/skills </dev/null   # exit=0
CLAUDE_CONFIG_DIR=$R/cfg claude plugin install mattpocock-skills@mattpocock </dev/null # exit=0
```
- Afterwards `cfg/settings.json` was **still a symlink**.
- `dot/settings.json` contained the new `extraKnownMarketplaces` and `enabledPlugins`.
- `effortLevel` had moved from first key to last, so keys get reordered.

**How the writer works.** #78162 (open) says it writes a temp file `settings.json.tmp.<pid>` next to the symlink target and renames it over the target. It resolves only **one hop**:
- Multi-hop chains fail with EROFS/EACCES if the middle hop is read-only.
- If the middle directory is writable, the middle symlink is *silently replaced by a regular file* (comments in #78162, reproduced on 2.1.327 and 2.1.339).
- Stow's per-file links are single-hop, so they are fine. Avoid linking a link.

**Other symlink fixes and bugs:**
- CL 2.1.181 / #67208: relative symlink under a symlinked `~/.claude` (the stow folded layout) → ENOENT. Fixed.
- CL 2.1.247: sandbox cleanup deleted "a dotfile-managed `~/.claude/settings.json` symlink (nix/home-manager, stow)". Fixed.
- CL 2.1.290: edits to the target of a symlinked settings file now ask the settings-file permission question.

**Instruction files through symlinks.** Plain and stow-symlinked `~/.claude/rules/*.md` both load as User (reviewer test). Relative imports inside them follow the target directory (#98011, see Q3).

**The Edit and Write tools refuse to write *through* a symlink** and point Claude at the target instead [perm] "Writes through a symlink". So asking Claude to edit a stowed `~/.claude/rules/x.md` edits the repo file. That is usually what you want.

## Q5. Plugins declaratively vs via CLI

**Declarative path.** User-settings `extraKnownMarketplaces` + `enabledPlugins: true` do trigger a fetch [pl-load] "Plugins and marketplaces that aren't on disk at session start":
- Plugins load at session start from `installed_plugins.json` and the cache, offline.
- After start, a declared marketplace missing from `known_marketplaces.json` is cloned, and enabled plugins that aren't cached are downloaded.
- External-source plugins are fetched only when user settings, an untracked local settings file or `--settings` set them true [pl-load].
- `claude-plugins-official` is also auto-added on the first interactive session (https://code.claude.com/docs/en/plugins/anthropic-marketplaces).

**Empirical test of the declarative path.** Fresh `CLAUDE_CONFIG_DIR=$R/cfg2`, containing only the settings.json above. Ran `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1 claude -p "say ok"`. Auth failed ("Not logged in"), yet:
- The marketplace was cloned into `plugins/marketplaces/mattpocock`.
- The plugin was cached at `plugins/cache/mattpocock/mattpocock-skills/1.3.2`.
- The session transcript's `skill_listing` included `mattpocock-skills:*`.
- But `installed_plugins.json` stayed `{"plugins": {}}`, and `claude plugin list` did not show the plugin.
- So the declarative path is partial and timing-dependent: the fetch happens after session start, and the plugin is not loaded until `/reload-plugins` or the next session.

**CLI path, run in the same sandbox:**

| Command | Result | Exit |
|---|---|---|
| `marketplace add` (first) | `✔ Successfully added marketplace: mattpocock (declared in user settings)` | 0 |
| `marketplace add` (repeat) | `Marketplace 'mattpocock' already on disk — declared in user settings` | 0 |
| `install` (first) | `✔ Successfully installed plugin … (scope: user)` | 0 |
| `install` (repeat) | `Plugin "mattpocock-skills@mattpocock" is already installed (scope: user)` | 0 |
| `enable` (already enabled) | `✘ Failed to enable plugin …: … is already enabled` | **1** |

- This matches [pl-cli]: exit codes are 0/1, "already installed" returns 0, and `enable --json` reports `alreadyInGoalState`.
- Install is promptless except for marketplace `command` sources or `headersHelper`. Without a TTY those are refused unless you pass `-y` or `--accept-command` [pl-cli].
  - [pl-cli] describes `-y` as "Ignored when the command runs inside a Claude Code session, such as from the Bash tool or a hook", and `--accept-command` has no effect there either.
  - So if Claude runs `install.sh`, a command-source marketplace install would exit 1.
  - This doesn't matter for GitHub sources like `mattpocock/skills` or `claude-plugins-official`.
- `marketplace add` writes `extraKnownMarketplaces` into user settings [pl-load]. So even the CLI approach mutates settings.json, which matters if settings.json is stowed.
- `owner/repo` sources clone via SSH first, then fall back to HTTPS. The test log showed `Cloning via SSH: git@github.com:mattpocock/skills.git`, and CL 2.1.288 confirms both transports are tried. A fresh machine without GitHub SSH keys should still work via HTTPS (not tested).

## Q6. Relocating and layering

- `CLAUDE_CONFIG_DIR` moves the whole config dir: "All settings, session history, and plugins are stored under this path" [env]. That includes `.claude.json` [dir]; the test showed `$R/cfg/.claude.json` created.
  - It is a relocation, not a layer.
  - It can be set from shell, user or managed settings, but is ignored in project or local `env` [env].
  - Open bugs: #113711 (with it set, starting in `$HOME` loads `~/.claude/settings.json` as project settings), #111548 (`~/.claude/ssh` still created), #98789.
  - XDG is not supported (#1455 open).
- Layering options that exist:
  - Precedence order: managed > `--settings` (per session) > project local > project > user [set].
  - `--setting-sources` [cli-reference https://code.claude.com/docs/en/cli-reference].
  - `autoMemoryDirectory` [mem].
  - `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1` with `--add-dir` [env].
  - Managed settings or managed CLAUDE.md at `/Library/Application Support/ClaudeCode/` [mem]. That is root-owned and meant for orgs.
- There is **no user-level include or merge** for settings.json, so "versioned base + local overrides" is not natively possible at user scope.

## Q7. Other tools' global instruction files (relevant to whether a shared AGENTS.md pays off)

| Tool | Global file | Notes |
|---|---|---|
| Codex | `~/.codex/AGENTS.md` | Or `$CODEX_HOME`. `AGENTS.override.md` takes priority (https://learn.chatgpt.com/docs/agent-configuration/agents-md, redirected from developers.openai.com/codex/guides/agents-md) |
| Gemini CLI | `~/.gemini/GEMINI.md` | Filename configurable via `context.fileName`, e.g. `["AGENTS.md", …]`; also supports `@file.md` imports (https://geminicli.com/docs/cli/gemini-md/) |
| opencode | `~/.config/opencode/AGENTS.md` | Per a comment in #95795; secondary, not verified at source |
| Cursor | Not verified | The docs URL redirected off-domain, so it wasn't followed |

Locally, there is no `~/.codex` or `~/.cursor`. `~/.gemini/` exists (Antigravity). A shared global AGENTS.md has **little current payoff** on this machine. If wanted later, one repo file can be stowed to several target names with in-repo relative symlinks.

## Q8. Prior art and pitfalls

### Primary sources (GitHub issues and changelog)
- Stow-specific bugs, all fixed: #67208 (relative symlink + symlinked `~/.claude`), CL 2.1.247 (sandbox deleting a stowed settings symlink), #3575 (2025, symlinked settings.json permission failures, closed), #764 (symlinked dir traversal, closed 2026-08).
- Still open: #78162 (symlink chains), #98011 (relative imports resolve against the symlink target), #102369 (CLAUDE.md *symlinked* to `~/AGENTS.md` double-loads).
- #87027 (open) asks for account-level sync of user config and auto memory. There is no official sync yet.
- `syncClaudeAiSkills: false` stops claude.ai account skills downloading into `~/.claude/skills/synced/` [ref].

### Survey of public dotfiles repos (secondary: community practice)

How I found them: `gh search code "enabledPlugins" --filename settings.json` and `gh api search/code` queries (`programs.claude-code`, `"stow" "claude" filename:Makefile`). For each repo I read the tree and install files via `gh api repos/<r>/git/trees` and `/contents`. All read on 2026-12-10, default branches.

| # | Repo | Files tracked under `~/.claude` | Mechanism | settings.json rewrite handling | Skills / agents / hooks / statusline |
|---|---|---|---|---|---|
| 1 | [simonbs/dotfiles](https://github.com/simonbs/dotfiles) | `CLAUDE.md`, `settings.json` | **GNU stow**: `mkdir -p ~/.claude && stow -t "$HOME/.claude" claude` (README). The package root *is* the `~/.claude` contents, so `~/.claude` itself is never folded | Symlinked as-is; Claude writes into the repo | `CLAUDE.md` is a single line, `@~/.codex/AGENTS.md`; the shared instructions live in `codex/AGENTS.md` |
| 2 | [aaronjameslang/dotfiles](https://github.com/aaronjameslang/dotfiles) | `CLAUDE.md`, `settings.json`, `hooks/*.sh`, `skills/<name>/` | **stow** (`packages/claude/.claude/…`, `stow -t $HOME claude`) | Versioned and symlinked. A `make fix` script (`settings-fix.js`) sorts keys and deletes `model` to tame churn | Hooks and skills stowed alongside |
| 3 | [sethdmoore/dotfiles](https://github.com/sethdmoore/dotfiles) | `CLAUDE.md`, `agents/`, `hooks/`, `skills/`, `bin/`; **not** settings.json | **stow** into `~/.config/claude`, with `CLAUDE_CONFIG_DIR="${XDG_CONFIG_HOME}/claude"` in `.profile` | **jq merge**: `settings.base.json` (+ `settings.work.json`) merged into the real, untracked settings.json. Template keys win, `permissions.allow` is unioned, foreign hooks are kept, `.bak` copy taken | Hooks and statusline stowed first so settings can point at them |
| 4 | [sorah/config](https://github.com/sorah/config) | `CLAUDE.md`, skills, own plugin marketplace (`.claude-plugin/marketplace.json`) | Custom scripts | **Generated + merged**: `settings.jsonnet` is built and deep-merged by `update-settings.rb` into the live file, "preserving keys Claude Code writes at runtime (alwaysThinkingEnabled, effortLevel, runtime-approved permissions…)". Hook groups are matched by `_id` | Distributes skills as its own marketplace |
| 5 | [perrin4869/dotfiles](https://github.com/perrin4869/dotfiles) | `CLAUDE.md` (one line: `@~/.agents/AGENTS.md`), `settings.json` (generated from `home/.claude/settings.json.in`) | **stow** (`stow -v home -t $(HOME)` after a `dirs` target runs `mkdir -p $(HOME)/.claude`, `mk/install.mk` ~78–89) plus **make** for settings | **Generate from template + local overrides**: `mk/build.mk` (~421–424) *regenerates* `~/.claude/settings.json` from the `.in` template (with `@HOME@` substituted) and an untracked local file, via `jq -s 'reduce .[] as $s ({}; . * $s)'`. This **overwrites** the live file and does not merge into it, so Claude's runtime writes are lost on rebuild. Because make tracks timestamps, it also skips the rebuild after Claude touches the output. Template declares `enabledPlugins`. Comments note there is no user-scope `settings.local.json` (`~/.claude/settings.local.json` "only applies to sessions started in ~ itself") and no XDG support (#1455) | n/a |
| 6 | [mizchi/chezmoi-dotfiles](https://github.com/mizchi/chezmoi-dotfiles) | `CLAUDE.md.tmpl`, `settings.json.tmpl`, `commands/`, `skills/`; also `dot_codex/AGENTS.md.tmpl` | **chezmoi** templates (copies) | Template is the source of truth (incl. `enabledPlugins`, `extraKnownMarketplaces`). Claude's local writes show up in `chezmoi diff` and are overwritten on `apply` | Commands and skills copied |
| 7 | [martinemde/dotfiles](https://github.com/martinemde/dotfiles) | `settings.json.tmpl`, `agents/`, `hooks/`, `output-styles/`, `CLAUDE.md` symlink | **chezmoi**; `symlink_CLAUDE.md` → `../.agents/AGENTS.md` | Template, overwritten on apply | **Canonical `~/.agents/`**: `~/.agents/AGENTS.md` is the user instructions, symlinked as `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.pi/agent/AGENTS.md`. `~/.claude/skills` is a symlink to `~/.agents/skills`, with `syncClaudeAiSkills: false` so synced skills don't leak to other tools. Agents are thin per-tool wrappers (`docs/coding-agents.md`) |
| 8 | [jesseleite/dotfiles](https://github.com/jesseleite/dotfiles) | `CLAUDE.md`, `settings.json`, `skills` (whole dir) | **dotbot** links (`install.conf.yaml`): `~/.claude/CLAUDE.md: agents/AGENTS.md`, `~/.claude/skills: agents/skills`, `~/.claude/settings.json: claude/settings.json` | Symlinked; committed file contains Claude-written keys (`effortLevel`), so churn is accepted | Whole `skills/` dir linked, so any synced skills would land in the repo |
| 9 | [saschagrunert/dotfiles](https://github.com/saschagrunert/dotfiles) | `CLAUDE.md`, `settings.json` | **home-manager** `mkOutOfStoreSymlink` (writable symlink into the checkout, not the Nix store) | Symlinked, writes go to the repo | Same `claude/CLAUDE.md` also linked as `~/.codex/AGENTS.md`. A second `CLAUDE_CONFIG_DIR` (`~/.claude-enmaas`) shares `projects/`, `history.jsonl`, `skills/`, `plugins/` via symlinks |
| 10 | [nix-community/home-manager `programs.claude-code`](https://github.com/nix-community/home-manager/tree/master/modules/programs/claude-code) | settings, context/CLAUDE.md, rules, agents, commands, hooks, skills, MCP, marketplaces | Nix module | Default: immutable store files (the read-only case in #78162 and settings.md "can't write to that file"). Opt-in `mutableSettings` jq-merges declared settings into writable files ("Declared values … replace existing values; undeclared values … preserved") | rules, agents, commands, hooks, skills are symlinked per file into the config dir |
| 11 | [kaihowl/dotfiles](https://github.com/kaihowl/dotfiles) | `settings.json` | holman-style `*.symlink` files | Symlinked; has a `claude/test.sh` asserting `~/.claude/settings.json` is a symlink into the repo and contains `permissions` | n/a |
| 12 | [frm/dotfiles](https://github.com/frm/dotfiles) | `settings.json` | `*.symlink` + `gln -srf` (relative symlinks) in `install` | Symlinked | n/a |
| 13 | [igalarzab/dotfiles](https://github.com/igalarzab/dotfiles) | `settings.json` (and others) | **dotbot**, suffix convention `*.claudesymlink` → `~/.claude/*` | Symlinked | n/a |

Reported breakage, mostly from the official issues:
- Nix/home-manager read-only or symlink-chain settings: #78162, CL 2.1.333 high CPU when settings link into `/nix/store`.
- Stow-folded `~/.claude` with relative links: #67208.
- Sandbox deleting a stowed symlink: CL 2.1.247.
- perrin4869's comments record the missing user-scope `settings.local.json` and XDG as the reasons for its generate-from-template approach.
- sorah's `setup.sh` comment says "Re-adding an existing marketplace or plugin is an error, not a no-op". That contradicts my exit-0 re-run tests on 2.1.332 (Q5), and is probably stale.

### Common patterns (secondary)
1. **Instructions:** almost everyone versions a global CLAUDE.md. Shared-with-Codex setups do one of:
   - symlink one file under several names (martinemde, saschagrunert, jesseleite);
   - make `CLAUDE.md` a one-line import of a canonical file elsewhere: `@~/.codex/AGENTS.md` (simonbs) or `@~/.agents/AGENTS.md` (perrin4869).
   - None of these surveyed repos put an `AGENTS.md` inside `~/.claude`.
2. **settings.json falls into three camps:**
   - (a) **Symlink or template the whole file**, accepting the churn or overwriting it on apply: simonbs, jesseleite, kaihowl, frm, igalarzab, saschagrunert, aaronjameslang (with a key-sort normaliser), the chezmoi repos.
   - (b) **Merge a hand-written base into the untracked live file**, keeping keys Claude wrote: sethdmoore (jq), sorah (jsonnet + Ruby), home-manager `mutableSettings` (jq).
   - (c) **Generate the file from a template + untracked local overrides**, overwriting it: perrin4869.
   - Camps (b) and (c) exist because Claude writes runtime keys and permission grants into the same file, and there is no user-scope `settings.local.json`.
3. **Plugins:** mostly declared via `enabledPlugins`/`extraKnownMarketplaces` in the versioned or templated settings (mizchi, jesseleite, perrin4869, home-manager `marketplaces`, which also pre-seeds `known_marketplaces.json`).
   - **sorah scripts them** in `setup.sh` (~218–225): `claude plugin marketplace add "$repo" || true`, `claude plugin add sorah-spec@sorah-marketplace || true`, and `claude plugin add sorah-chief@… && claude plugin disable sorah-chief@… || true`.
   - On 2.1.332, `claude plugin --help` lists `install|i` but no `add` subcommand. So `plugin add` may fail, and `|| true` would hide it (I didn't run `plugin add` itself).
   - sorah's comment that re-adding is an error disagrees with my tests, where repeat `marketplace add` and `install` exit 0.
   - For MCP servers, sorah uses an idempotent idiom: `claude mcp get <name> >/dev/null 2>&1 || claude mcp add -s user <name> -t http <url>`.
4. **Skills/agents/hooks/statusline:** stowed or linked per file or per skill directory. Whole-dir links for `skills/` appear (jesseleite, martinemde), with martinemde disabling `syncClaudeAiSkills` to keep downloads out.

### What this changes for this repo
- It confirms the stow layout: a `claude` package whose contents mirror `~/.claude/…`, with `mkdir -p ~/.claude` before stow. simonbs and perrin4869 do exactly this, and so does this repo's `install.sh` for its other packages.
- It confirms per-entry links for skills.
- **settings.json options, simplest first.**
  1. Don't version it; run `claude plugin` commands.
  2. **Seed-copy**: copy a versioned `settings.base.json` to `~/.claude/settings.json` only if the latter is missing. After that it's local and Claude-owned. This needs no merge logic, and later base changes need applying by hand.
  3. Stow it and accept the diffs.
  4. Merge a base into the live file (camp b; reference: sethdmoore and sorah).
- **If you merge, the rules matter.** The reviewer tested with jq 1.7:
  - `live * base` replaces arrays. User-scope `permissions.allow` grants were lost, and a foreign `Stop` hook was dropped.
  - Base scalars re-override local changes. A plugin disabled via `/plugin` flipped back to `true`, so `enabledPlugins` in the base conflicts with local enable/disable.
  - `base * live` means base changes never apply.
  - Keys removed from the base persist in the live file.
  - A missing live file makes jq exit 2 ("null cannot be multiplied"), so seed `{}` first.
  - Invalid live JSON makes jq exit 5 with empty output, so a naive `> settings.json` redirect truncates the real file.
  - Required rules:
    - base wins on the keys it names;
    - union `permissions.allow` and `permissions.deny`;
    - merge hooks by command;
    - seed `{}` if the file is missing;
    - write to a temp file, then `mv`, keeping a `.bak`;
    - remove dropped keys by hand.
  - sethdmoore's `claude/Makefile` implements most of these in about 8 dense jq lines.
  - Precedence limits the damage. Project, local, `--settings` and managed settings still override user settings [set], and "don't ask again" grants usually go to the project's `.claude/settings.local.json` [perm]. Loss is therefore limited to user-scope allow rules.
  - Keep `settings.base.json` **outside** the stowed tree (e.g. `claude/settings.base.json` beside the package, not under `claude/.claude/`). Otherwise stow links it into `~/.claude`.
  - `jq` is already in the Brewfile.
- Nothing found argues for an `AGENTS.md` inside `~/.claude`. Shared setups either keep the canonical file elsewhere (`~/.agents/AGENTS.md`, `~/.codex/AGENTS.md`), which is not an ancestor-walk match, or don't share at all.

### Pitfalls specific to this repo
1. Stow tree-folding `~/.claude`, `~/.claude/skills` or `~/.claude/rules` into the repo. Prevent it the way `install.sh` already does for other packages: `mkdir -p` the target dirs before `stow` (recommendation 4).
2. Hooks in settings.json use the absolute path `/Users/<user>/.config/iterm2/cc-status`, which isn't portable across usernames. Hook commands run in a shell, so a `~/` form should work (untested).
3. Claude-written keys (`effortLevel`, `tui`, `skipAutoPermissionPrompt`, `remoteControlAtStartup`, `agentPushNotifEnabled`, …) mix with hand-written ones in one file.
4. The repo-root `.claude/` is project config. Keep the stow package separate (`claude/.claude/…`) and add it to the `stow` list in `install.sh` explicitly.

## Confidence & open questions

**High** (docs + changelog + local or reviewer test):
- file locations (Q1);
- project-only AGENTS.md (Q2);
- import rules (Q3);
- single-hop write-through keeping the link (Q4);
- CLI idempotency and exit codes (Q5);
- `CLAUDE_CONFIG_DIR` scope (Q6).

**High** (reviewer test, 2.1.332, throwaway HOME outside the scratchpad):
- Plain and stow-symlinked `~/.claude/rules/*.md` both load as User.
- `@~/` imports expand from `~/.claude/CLAUDE.md` and from a stowed rule.
- A symlinked imported file loads, listed under its link path.
- An un-imported `~/.claude/AGENTS.md` loads as Project in a directory without CLAUDE.md, and not in one with a CLAUDE.md.
- An imported AGENTS.md is deduplicated: loaded once, as User.
- #98011 reproduced in both a stowed rule and a stowed imported file.
- **Method:** `HOME=$H claude -p "/context"` prints the Memory Files table without auth. Add `--debug-file` for the loader's reasons.
  - My own runs inside the session scratchpad could not show loading, because Claude Code refuses to load instruction files there ("is in a session's scratchpad … move it out of that folder").
  - **Set `HOME` to its realpath** (`/private/tmp/…`, not `/tmp/…`). With the `/tmp` spelling, the AGENTS.md walk counted `~/.claude/CLAUDE.md` as an ancestor `.claude/CLAUDE.md` and disabled itself. Anyone whose home path goes through a symlink could hit the same thing.

**Medium:**
- Declarative plugin auto-install in an authenticated interactive session. Only an unauthenticated `-p` run was tested; it fetched but didn't record an install.

**Secondary** (community practice, not official): all of the Q8 survey; the patterns are as observed in each repo's current default branch.

**Not tested:**
- the four-hop import limit (docs only);
- Cursor's global rules;
- HTTPS fallback without SSH keys;
- whether `~/.claude/settings.local.json` applies only when cwd is `~` (perrin4869 asserts this; unverified).

Test artefacts are left in `$R` (`cfg/`, `cfg2/`, `homeA/`, `debugA.log`, `docs/`, `hm-*.nix`).
