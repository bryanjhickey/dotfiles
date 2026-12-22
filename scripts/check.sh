#!/usr/bin/env bash
# Static checks for the repo: shell syntax and lint, JSON and plist validity,
# and a stow dry run of every package install.sh links. Changes nothing.
# Run locally with ./scripts/check.sh; CI runs the same script.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

failed=0
pass() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$1"; failed=1; }
run() { # run <label> <command…>: print pass/fail, show output on failure
  local label=$1 out; shift
  if out=$("$@" 2>&1); then pass "$label"; else fail "$label"; printf '%s\n' "$out" | sed 's/^/      /'; fi
}

echo "zsh syntax"
for f in install.sh zsh/.zshenv zsh/.config/zsh/.zshrc zsh/.config/zsh/*.zsh scripts/progress.sh scripts/profile.sh; do
  run "$f" zsh -n "$f"
done

echo "shellcheck"
while IFS= read -r f; do
  run "$f" shellcheck -x -P SCRIPTDIR "$f"
done < <(git ls-files | while IFS= read -r f; do
  [[ -f $f && ! -L $f ]] && grep -qE '^#!.*\b(ba)?sh$' <<<"$(head -1 "$f")" && echo "$f"
done)
run "scripts/progress.sh (as bash)" shellcheck -s bash scripts/progress.sh

echo "Brewfiles"
# Each profile in scripts/profile.sh needs a Brewfile.<profile>, and every
# Brewfile must parse.
read -r -a profiles <<<"$(sed -nE 's/^profiles=\((.*)\)$/\1/p' scripts/profile.sh)"
[[ ${#profiles[@]} -gt 0 ]] || fail "couldn't read profiles=(…) from scripts/profile.sh"
for p in "${profiles[@]}"; do
  [[ -f Brewfile.$p ]] || fail "profile $p has no Brewfile.$p"
done
for f in Brewfile Brewfile.*; do
  run "$f" brew bundle list --all --file="$f"
done

echo "JSON"
while IFS= read -r f; do run "$f" jq empty "$f"; done < <(git ls-files '*.json')

echo "plists"
while IFS= read -r f; do run "$f" plutil -lint "$f"; done < <(git ls-files '*.plist')

echo "absolute symlinks"
# Stow aborts every package if one holds an absolute symlink, so keep them out.
abs=$(git ls-files -s | awk '$1 == "120000" {print $4}' | while IFS= read -r f; do
  [[ $(readlink "$f") == /* ]] && echo "$f"
done)
if [[ -z $abs ]]; then pass "none"
else fail "stow refuses these; create them in install.sh"; while IFS= read -r f; do printf '      %s\n' "$f"; done <<<"$abs"; fi

echo "stow dry run"
# Read the package list from install.sh so it can't drift.
# shellcheck disable=SC2016 # the literal $HOME in the pattern is intended
read -r -a packages <<<"$(sed -nE 's/^stow --target="\$HOME" (.*)$/\1/p' install.sh)"
if [[ ${#packages[@]} -eq 0 ]]; then
  fail "couldn't find the stow line in install.sh"
else
  target=$(mktemp -d)
  for p in "${packages[@]}"; do
    run "$p" stow --no --verbose=0 --target="$target" "$p"
  done
  rm -rf "$target"
fi

if [[ $failed -ne 0 ]]; then echo; echo "Checks failed."; exit 1; fi
echo; echo "All checks passed."
