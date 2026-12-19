REPO_ROOT=$HOME/repositories/sabrehagen/desktop-environment

# Export desktop environment shell configuration
eval "$($REPO_ROOT/docker/scripts/environment.sh)"

# Copy repository scripts to the host and restart desktop environment
tar --create --directory $REPO_ROOT docker/scripts | $HOME/.config/scripts/host-ssh.sh '
  HOST_REPO_ROOT=$(mktemp --directory)
  tar --extract --directory $HOST_REPO_ROOT
  tmux new-session -d "DESKTOP_ENVIRONMENT_GITHUB_USER='$DESKTOP_ENVIRONMENT_GITHUB_USER' $HOST_REPO_ROOT/docker/scripts/restart.sh; rm -rf $HOST_REPO_ROOT"
'
