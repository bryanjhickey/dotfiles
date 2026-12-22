# Sourced by install.sh. Settles two things about this Mac and saves them:
#   DOTFILES_PROFILE  personal or coah: picks the Brewfile layer
#                     (Brewfile.<profile>) and zsh/.config/zsh/profile-<profile>.zsh
#   COMPUTER_NAME     the name in Finder, AirDrop and Sharing; also sets the
#                     local network name (<name>.local)
#
# Answers are saved outside the repo, in ~/.config/dotfiles/profile.env, and
# asked for only once. To change one, edit that file and re-run ./install.sh.
# DOTFILES_PROFILE=coah COMPUTER_NAME=pulpit ./install.sh skips the questions.

profiles=(personal coah)
profile_file="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/profile.env"

# Values given on the command line win over the saved ones.
_cli_profile=${DOTFILES_PROFILE:-} _cli_name=${COMPUTER_NAME:-}
[[ -r $profile_file ]] && source "$profile_file"
DOTFILES_PROFILE=${_cli_profile:-${DOTFILES_PROFILE:-}}
COMPUTER_NAME=${_cli_name:-${COMPUTER_NAME:-}}
unset _cli_profile _cli_name

while (( ! ${profiles[(Ie)${DOTFILES_PROFILE:-}]} )); do
  [[ -n ${DOTFILES_PROFILE:-} ]] && echo "  Unknown profile '$DOTFILES_PROFILE'."
  if [[ ! -t 0 ]]; then
    echo "  No profile set and no terminal to ask. Re-run with DOTFILES_PROFILE=${(j:|:)profiles}."
    exit 1
  fi
  read "DOTFILES_PROFILE?  Which profile is this Mac? (${(j:/:)profiles}): "
done

if [[ -z $COMPUTER_NAME ]]; then
  current_name=$(scutil --get ComputerName 2>/dev/null)
  if [[ -t 0 ]]; then
    read "COMPUTER_NAME?  Computer name [$current_name]: "
  fi
  COMPUTER_NAME=${COMPUTER_NAME:-$current_name}
fi

mkdir -p "${profile_file:h}"
{
  print -r -- "DOTFILES_PROFILE=$DOTFILES_PROFILE"
  print -r -- "COMPUTER_NAME=${(qq)COMPUTER_NAME}"
} >| "$profile_file"
export DOTFILES_PROFILE COMPUTER_NAME
echo "  Profile: $DOTFILES_PROFILE, name: $COMPUTER_NAME (saved in ${profile_file/#$HOME/~})"

# The local network name allows only letters, digits and hyphens.
local_host_name=${${COMPUTER_NAME// /-}//[^A-Za-z0-9-]/}
if [[ $(scutil --get ComputerName 2>/dev/null) != "$COMPUTER_NAME" ||
      $(scutil --get LocalHostName 2>/dev/null) != "$local_host_name" ]]; then
  echo "  Naming this Mac '$COMPUTER_NAME' ($local_host_name.local); sudo may ask for your password."
  sudo scutil --set ComputerName "$COMPUTER_NAME"
  sudo scutil --set LocalHostName "$local_host_name"
fi
