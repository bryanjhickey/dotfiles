# Dotfiles Context

Domain vocabulary for this personal macOS provisioning repo. Defined so that
docs, commit messages, and future refactors name the same thing the same way.

## Language

### Journal capture

**Journal**:
The single plain-text file at `~/Documents/journal.md`. The canonical quick-capture target — always available, independent of any app.
_Avoid_: log, diary, notes file.

**Note** (entry):
A timestamped line appended to the **Journal** — `YYYY-MM-DD HH:MM — text`. Also the name of the shell function and Raycast command that create one.
_Avoid_: entry, jot.

**Stamp**:
A day header appended to the **Journal** — `## Friday 29 May 2026`. Gives the day a clean section to write under. Run by hand with `scripts/journal.sh stamp`; the 6am LaunchAgent that used to add one each morning was removed.
_Avoid_: header, heading, divider.

**journal module**:
`scripts/journal.sh` — the one implementation of journal capture, exposing `note` and `stamp` subcommands. Every caller (the zsh `note` function, the Raycast `journal` command) is a thin **adapter** over it.
_Avoid_: journal script (when you mean the module specifically), helper.

**Obsidian daily note**:
A *separate* capture target inside an Obsidian vault (`$OBSIDIAN_VAULT`), reached by the `obs` and `daily` functions. NOT the **Journal** — different file, different tool, deliberately decoupled so the **Journal** works with no vault configured.
_Avoid_: daily note (unqualified — ambiguous with the Journal's daily Stamp).

### Profiles

**Profile**:
What this Mac is for: `personal` or `coah` (City on a Hill). Chosen once, on the first run of `install.sh`, and saved outside the repo in `~/.config/dotfiles/profile.env` as `DOTFILES_PROFILE`. One per Mac; there are no separate per-profile macOS logins.
_Avoid_: machine type, role, environment.

**Computer name**:
The Mac's name in Finder, AirDrop and Sharing, saved next to the **Profile** as `COMPUTER_NAME`. The `.local` network name is derived from it (spaces become hyphens, other punctuation is dropped).
_Avoid_: hostname (macOS keeps three separate names; this is `ComputerName`).

**Base**:
What every Mac gets whatever its **Profile**: `Brewfile`, every Stow package, the LaunchAgents.
_Avoid_: core, common.

**Layer**:
A **Profile**'s additions on top of **Base**: `Brewfile.<profile>` and `zsh/.config/zsh/profile-<profile>.zsh`.
_Avoid_: overlay, extra Brewfile.

## Flagged ambiguities

- **"daily note" vs "daily stamp"** — *daily note* means the **Obsidian daily note** (the `obs`/`daily` target); the Journal's morning header is the **Stamp**. Don't call the Stamp a "daily note".
- **"journal" the file vs the command vs the module** — *the Journal* is the file; *`note`/`journal`* are the commands that write to it; *the journal module* is `scripts/journal.sh` behind them.

## Example

> **Dev:** Should `stamp` call `note`?
> **Bryan:** No — it adds a **Stamp**, not a **Note**. Both go through the **journal module** (`journal.sh stamp` vs `journal.sh note`), so the format stays consistent, but they're different subcommands.
> **Dev:** And `obs` writes there too?
> **Bryan:** No, `obs` hits the **Obsidian daily note** — a separate target. The **Journal** is plain text and works even with no vault set.
