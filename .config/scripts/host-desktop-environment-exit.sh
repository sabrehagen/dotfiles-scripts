REPO_ROOT=$HOME/repositories/sabrehagen/desktop-environment

# Copy repository scripts to the host and stop desktop environment
tar --create --directory $REPO_ROOT docker/scripts | $HOME/.config/scripts/host-ssh.sh '
  HOST_REPO_ROOT=$(mktemp --directory)
  tar --extract --directory $HOST_REPO_ROOT
  tmux new-session -d "$HOST_REPO_ROOT/docker/scripts/stop.sh; rm -rf $HOST_REPO_ROOT"
'
