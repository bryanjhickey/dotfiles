# Sourced by install.sh. Sets DOTFILES_PROFILE to this Mac's profile, which
# picks the Brewfile layer (Brewfile.personal or Brewfile.coah) and the zsh
# settings in zsh/.config/zsh/profile-<name>.zsh.
#
# The answer is saved outside the repo, in ~/.config/dotfiles/profile.env, and
# asked for only once. To change it, edit that file and re-run ./install.sh.
# DOTFILES_PROFILE=coah ./install.sh skips the question on a new Mac.

profiles=(personal coah)
profile_file="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env"

if [[ -z ${DOTFILES_PROFILE:-} && -r $profile_file ]]; then
  source "$profile_file"
fi

while (( ! ${profiles[(Ie)${DOTFILES_PROFILE:-}]} )); do
  [[ -n ${DOTFILES_PROFILE:-} ]] && echo "  Unknown profile '$DOTFILES_PROFILE'."
  if [[ ! -t 0 ]]; then
    echo "  No profile set and no terminal to ask. Re-run with DOTFILES_PROFILE=${(j:|:)profiles}."
    exit 1
  fi
  read "DOTFILES_PROFILE?  Which profile is this Mac? (${(j:/:)profiles}): "
done

mkdir -p "${profile_file:h}"
print -r -- "DOTFILES_PROFILE=$DOTFILES_PROFILE" >| "$profile_file"
export DOTFILES_PROFILE
echo "  Profile: $DOTFILES_PROFILE (saved in ${profile_file/#$HOME/~})"
