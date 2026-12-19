# Kill any previous desktop environment builds
$HOME/.config/scripts/tmux-kill-desktop-environment-build.sh

SESSION_NAME=desktop-environment-build-dotfiles-$(date +%s)
GOTOP_PROCESS=gotop-build-$(date +%s | tail -c 3)

# Start desktop environment build dotfiles
tmux new-session \
  -d \
  -s $SESSION_NAME \
  -x 108 \
  -y 50 \
  zsh -c "\
    BUILDKIT_PROGRESS=plain $HOME/repositories/sabrehagen/desktop-environment/docker/scripts/build-dotfiles.sh 2>&1 | grcat conf.dockerbuild; \
    $HOME/.config/scripts/host-ssh.sh pkill -STOP -x $GOTOP_PROCESS; \
    sleep infinity \
  " \
  2>/dev/null

# Open a gotop host network monitor in the build session
tmux split-window -t $SESSION_NAME zsh -c "$HOME/.config/scripts/host-network.sh $GOTOP_PROCESS; sleep infinity"
tmux resize-pane -t $SESSION_NAME:1 -y 11
