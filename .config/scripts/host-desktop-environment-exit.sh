REPO_ROOT=$HOME/repositories/sabrehagen/desktop-environment

# Copy repository scripts to the host and stop desktop environment
tar --create --directory $REPO_ROOT docker/scripts | $HOME/.config/scripts/host-ssh.sh '
  HOST_CONTAINER_SCRIPTS=$(mktemp --directory)
  tar --extract --directory $HOST_CONTAINER_SCRIPTS
  tmux new-session -d "$HOST_CONTAINER_SCRIPTS/docker/scripts/stop.sh; rm -rf $HOST_CONTAINER_SCRIPTS"
'
