REPO_ROOT=$HOME/repositories/sabrehagen/desktop-environment
eval "$($REPO_ROOT/docker/scripts/environment.sh)"

# Stop desktop environment
tar --create --directory $REPO_ROOT docker/scripts | $HOME/.config/scripts/host-ssh.sh '
  TMP=$(mktemp --directory)
  tar --extract --directory $TMP
  tmux new-session -d "DESKTOP_ENVIRONMENT_CONTAINER_TAG='$DESKTOP_ENVIRONMENT_CONTAINER_TAG' DESKTOP_ENVIRONMENT_GITHUB_USER='$DESKTOP_ENVIRONMENT_GITHUB_USER' $TMP/docker/scripts/stop.sh; rm -rf $TMP"
'
