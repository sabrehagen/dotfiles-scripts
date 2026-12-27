# Start the tmux server for daemonised services
tmux start-server

# Launch system bus
tmux new-session \
  -d \
  -s dbus-system-bus \
  sudo dbus-daemon \
  --nofork \
  --nopidfile \
  --system \
  2>/dev/null

# Launch session bus
tmux new-session \
  -d \
  -s dbus-session-bus \
  dbus-daemon \
  --address=unix:path=$XDG_RUNTIME_DIR/dbus-session-bus \
  --nofork \
  --nopidfile \
  --session \
  2>/dev/null

# Disable nvidia egl vendor when no nvidia gpu is present
if [ ! -e /dev/nvidiactl ]; then
  sudo rm --force /usr/share/glvnd/egl_vendor.d/10_nvidia.json
fi

if [ $DESKTOP_ENVIRONMENT_X_HEADLESS != 1 ] && [ -w /dev/tty$DESKTOP_ENVIRONMENT_X_TTY ]; then
  # Use nvidia as primary gpu on non-laptop hosts
  if ! grep -qE '^(8|9|10|11|14)$' /sys/class/dmi/id/chassis_type 2>/dev/null; then
    sudo sed -i 's/"PrimaryGPU" "no"/"PrimaryGPU" "yes"/' /etc/X11/xorg.conf.d/20-nvidia.conf
  fi

  # Start x server on virtual terminal if attached to the container
  tmux new-session \
    -d \
    -s x11 \
    xinit -- $DESKTOP_ENVIRONMENT_X_DISPLAY vt0$DESKTOP_ENVIRONMENT_X_TTY \
    2>/dev/null

  # Switch to the virtual terminal
  sudo chvt $DESKTOP_ENVIRONMENT_X_TTY
else
  # Start headless x server
  tmux new-session \
    -d \
    -s x11 \
    $HOME/.config/scripts/xvfb.sh \
    2>/dev/null
fi

# Wait until x server is running before proceeding
until xset -q >/dev/null; do sleep 0.1; done

# Check if secrets required for private services exist
SECRETS_EXIST=$(test -d $HOME/.ssh-private; echo $?)

# Start arbtt
tmux new-session \
  -d \
  -s arbtt \
  arbtt-capture \
  2>/dev/null

# Start arbtt dashboard
tmux new-session \
  -d \
  -s arbtt-dashboard \
  $HOME/.config/arbtt/server.py \
  2>/dev/null

# Start cron dotfiles build watcher
tmux new-session \
  -d \
  -s cron-dotfiles-build \
  $HOME/.config/scripts/cron-desktop-environment-build-dotfiles-trigger.sh \
  2>/dev/null

# Start cron vcsh update
tmux new-session \
  -d \
  -s cron-vcsh-update \
  $HOME/.config/scripts/cron-vcsh-update.sh \
  2>/dev/null

# Start cron wallpaper rotation
tmux new-session \
  -d \
  -s cron-wallpaper \
  $HOME/.config/scripts/cron-wallpaper.sh \
  2>/dev/null

# Start desktop environment shell
tmux new-session \
  -d \
  -s desktop-environment-shell \
  zsh --login \
  2>/dev/null

# Start dotfiles startup update
tmux new-session \
  -d \
  -s dotfiles-startup-update \
  zsh -c "vcsh dotfiles-scripts pull; $HOME/.config/scripts/startup.sh" \
  2>/dev/null

# Start emacs-keys
tmux new-session \
  -d \
  -s emacs-keys \
  $HOME/.config/scripts/emacs-keys.py \
  2>/dev/null

# Start github actions runner
if [ $SECRETS_EXIST -eq 0 ] && [ $HOSTNAME = $SERVER_HOSTNAME ]; then
  tmux new-session \
    -d \
    -e BUILDX_BUILDER=ci \
    -s github-actions-runner-desktop-environment \
    github-actions-runner sabrehagen desktop-environment \
    2>/dev/null
fi

# Start gnome-keyring
if [ $SECRETS_EXIST -eq 0 ]; then
  tmux new-session \
    -d \
    -s gnome-keyring \
    gnome-keyring-daemon \
    --components secrets \
    --foreground \
    --replace \
    2>/dev/null
fi

# Start handy
tmux new-session \
  -d \
  -s handy \
  handy --start-hidden \
  2>/dev/null

# Start hermes
if [ $HOSTNAME = $SERVER_HOSTNAME ]; then
  tmux new-session \
    -d \
    -s hermes \
    hermes gateway run \
    2>/dev/null
fi

# Start hotplug focusrite
tmux new-session \
  -d \
  -s hotplug-focusrite \
  $HOME/.config/scripts/hotplug-focusrite.sh \
  2>/dev/null

# Start hotplug monitor
tmux new-session \
  -d \
  -s hotplug-monitor \
  $HOME/.config/scripts/hotplug-monitor.sh \
  2>/dev/null

# Start mpd
tmux new-session \
  -d \
  -s mpd \
  mpd --no-daemon \
  2>/dev/null

# Start mouse disabler
true || tmux new-session \
  -d \
  -s disable-mouse \
  $HOME/.config/scripts/disable-mouse.sh \
  2>/dev/null

# Start obs camera recovery
tmux new-session \
  -d \
  -s obs-camera-recovery \
  $HOME/.config/obs-studio/scripts/obs-camera-recovery.sh \
  2>/dev/null

# Start op session daemon
tmux new-session \
  -d \
  -s op-session-daemon \
  $HOME/.config/scripts/op-session-daemon.sh \
  2>/dev/null

# Start openvpn
if [ $SECRETS_EXIST -eq 0 ] && false; then
  tmux new-session \
    -d \
    -s openvpn \
    sudo openvpn \
    --config $HOME/.config/openvpn/default.ovpn \
    --auth-user-pass $HOME/.config/openvpn/credentials \
    --dev-node $HOME/.config/openvpn/tun \
    2>/dev/null
fi

# Start pipewire, wireplumber, pipewire-pulse
tmux new-session \
  -d \
  -s pipewire-stack \
  pipewire 2>/dev/null && \
  tmux split-window -v -t pipewire-stack pipewire-pulse && \
  tmux split-window -v -t pipewire-stack wireplumber && \
  tmux select-layout -t pipewire-stack even-vertical

# Start pulseaudio
# tmux new-session \
#   -d \
#   -s pulseaudio \
#   pulseaudio --daemonize=no \
#   2>/dev/null

# Start picom
if [ $DESKTOP_ENVIRONMENT_X_HEADLESS != 1 ]; then
  tmux new-session \
    -d \
    -s picom \
    picom \
    2>/dev/null
fi

# Start postgres
tmux new-session \
  -d \
  -s postgres \
  sudo pg_ctlcluster 16 main start --foreground \
  2>/dev/null

# Start rclone
if [ $SECRETS_EXIST -eq 0 ]; then
  tmux new-session \
    -d \
    -s rclone \
    $HOME/.config/rclone/mount.sh \
    2>/dev/null
fi

# Start redshift
tmux new-session \
  -d \
  -s redshift \
  redshift -l 48.8619:2.4506 -t 6500:3600 \
  2>/dev/null

# Restore i3 layout
if [ $SECRETS_EXIST -eq 0 ]; then
  tmux new-session \
    -d \
    -s restore-layout \
    $HOME/.config/i3/restore-layout.sh \
    2>/dev/null

  tmux set-option -t restore-layout remain-on-exit on
fi

# Start screenpipe
if [ $SECRETS_EXIST -eq 0 ] && [ $HOSTNAME != $SERVER_HOSTNAME ]; then
  tmux new-session \
    -d \
    -s screenpipe \
    screenpipe \
    2>/dev/null
fi

# Start selkies
if [ $DESKTOP_ENVIRONMENT_X_HEADLESS = 1 ]; then
  tmux new-session \
    -d \
    -s selkies \
    $HOME/.config/scripts/selkies.sh \
    2>/dev/null
fi

# Start ssh-agent
tmux new-session \
  -d \
  -s ssh-agent \
  ssh-agent -D -a $SSH_AUTH_SOCK \
  2>/dev/null

# Start sshd
sudo mkdir -p /run/sshd
tmux new-session \
  -d \
  -s sshd \
  sudo /usr/sbin/sshd -D -e \
  2>/dev/null

# Start t3 code servers
if [ $SECRETS_EXIST -eq 0 ]; then
  tmux new-session \
    -d \
    -s t3code \
    t3code serve --base-dir $HOME/.t3/server --tailscale-serve \
    2>/dev/null

  if [ $HOSTNAME = $SERVER_HOSTNAME ]; then
    tmux new-session \
      -d \
      -s t3code-security \
      t3code serve --base-dir $HOME/.t3/server-security --port 3774 --tailscale-serve --tailscale-serve-port 3774 \
      2>/dev/null
  fi
fi

# Start tailscale
if [ $SECRETS_EXIST -eq 0 ]; then
  # Start tailscaled
  tmux new-session \
    -d \
    -s tailscaled \
    $HOME/.local/bin/tailscaled \
    2>/dev/null

  # Join tailscale network
  $HOME/.local/bin/tailscale-up >/dev/null 2>&1 &
fi

# Start transmission
tmux new-session \
  -d \
  -s transmission \
  transmission-daemon \
  --bind-address-ipv4 localhost \
  --config-dir $HOME/.config/transmission \
  --download-dir $HOME/torrents \
  --foreground \
  --no-auth \
  --rpc-bind-address localhost \
  --watch-dir $HOME/torrents/.watch \
  2>/dev/null

# Start unclutter
tmux new-session \
  -d \
  -s unclutter \
  unclutter \
  --ignore-scrolling \
  --not kdenlive \
  --timeout 0.15 \
  2>/dev/null

# Start vikunja
if [ $HOSTNAME = $SERVER_HOSTNAME ]; then
  tmux new-session \
    -d \
    -s vikunja \
    vikunja \
    2>/dev/null
fi

# Launch wallpaper daemon
tmux new-session \
  -d \
  -s wallpaper \
  $HOME/.config/scripts/wallpaper-daemon.sh \
  2>/dev/null

# Start xautolock
tmux new-session \
  -d \
  -s xautolock \
  xautolock \
  -locker $HOME/.config/i3/lockscreen.sh \
  -time 10 \
  2>/dev/null

# Start xsettingsd
tmux new-session \
  -d \
  -s xsettingsd \
  xsettingsd \
  2>/dev/null

# Take ownership of docker volumes
tmux new-session \
  -d \
  -s take-ownership \
  $DESKTOP_ENVIRONMENT_SOURCE_DESKTOP_ENVIRONMENT/docker/scripts/take-ownership.sh \
  2>/dev/null

tmux set-option -t take-ownership remain-on-exit on

# Update desktop environment application sources
tmux new-session \
  -d \
  -s sources-update \
  $DESKTOP_ENVIRONMENT_SOURCE_DESKTOP_ENVIRONMENT/docker/scripts/sources-update.sh \
  2>/dev/null

tmux set-option -t sources-update remain-on-exit on
