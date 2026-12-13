#!/usr/bin/env zsh

# Exit if private environment file does not exist
if [ ! -f $HOME/.zshenv-private ]; then
  exit 0
fi

# Load private environment variables
source $HOME/.zshenv-private

# Export private environment variables to tmux server
sed -nE 's/^export ([A-Za-z_][A-Za-z0-9_]*)=.*/\1/p' $HOME/.zshenv-private | \
  sort -u | \
  while IFS= read -r VAR; do
    tmux set-environment -g "$VAR" "$(printenv "$VAR")" 2>/dev/null
  done
