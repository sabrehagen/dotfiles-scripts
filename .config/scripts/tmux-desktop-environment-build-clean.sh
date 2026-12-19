# Kill any previous desktop environment builds
$HOME/.config/scripts/tmux-kill-desktop-environment-build.sh

SESSION_NAME=desktop-environment-build-clean-$(date +%s)

# Start desktop environment build clean
tmux new-session \
  -d \
  -s $SESSION_NAME \
  -x 108 \
  -y 50 \
  zsh -c "\
    BUILDKIT_PROGRESS=plain $HOME/repositories/sabrehagen/desktop-environment/docker/scripts/build-clean.sh 2>&1 | grcat conf.dockerbuild; \
    $HOME/.config/scripts/host-ssh.sh 'kill -STOP \$(pgrep gotop | sort -nr | head -n1)'; \
    sleep infinity \
  " \
  2>/dev/null

# Open a gotop host network monitor in the build session
tmux split-window -t $SESSION_NAME $HOME/.config/scripts/host-network.sh
tmux resize-pane -t $SESSION_NAME:1 -y 11
