REPO_ROOT=$HOME/repositories/sabrehagen/desktop-environment

# Copy repository scripts to the host and stop desktop environment
tar --create --directory $REPO_ROOT docker/scripts | $HOME/.config/scripts/host-ssh.sh '
  TMP=$(mktemp --directory)
  tar --extract --directory $TMP
  tmux new-session -d "$TMP/docker/scripts/stop.sh; rm -rf $TMP"
'
