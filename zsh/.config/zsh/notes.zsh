# Quick-capture commands for Obsidian + plain-text notes.
#
# `note <text>`      Append a timestamped line to ~/Documents/journal.md.
#                    Stays out of any Obsidian vault by design — works even
#                    when no vault is configured.
#
# `obs <text>`       Same idea, but appends to today's daily note inside an
#                    Obsidian vault ($OBSIDIAN_VAULT, set by profile-personal.zsh).
#
# `daily`            Open today's daily note in Obsidian. Requires the
#                    Daily Notes core plugin enabled in your active vault.

# Personal Macs set OBSIDIAN_VAULT in profile-personal.zsh. Elsewhere it's
# empty, so obs fails loudly instead of writing somewhere unexpected.
: ${OBSIDIAN_VAULT:=""}

# The repo this file lives in, found by resolving the Stow symlink
# (zsh/.config/zsh/notes.zsh → three levels up), so the clone can live anywhere.
_dotfiles_dir="${${(%):-%x}:A:h:h:h:h}"

note() {
  "$_dotfiles_dir/scripts/journal.sh" note "$@"
}

obs() {
  local entry="${*:?usage: obs <text>}"
  if [[ -z "$OBSIDIAN_VAULT" ]]; then
    print -u2 "obs: OBSIDIAN_VAULT isn't set (personal profile only: see profile-personal.zsh)"
    return 1
  fi
  local today
  today="$(date '+%Y-%m-%d')"
  local file="${OBSIDIAN_VAULT}/Daily/${today}.md"
  mkdir -p "$(dirname "$file")"
  printf -- "- %s — %s\n" "$(date '+%H:%M')" "$entry" >> "$file"
  printf "  appended to %s\n" "${file/$HOME/~}"
}

daily() {
  open "obsidian://daily"
}
