#!/bin/sh

trigger() {
  DESKTOP_ENVIRONMENT_LAST_MODIFIED=$(cat $HOME/repositories/sabrehagen/desktop-environment/.cachebust-dotfiles 2>/dev/null || echo 0)
  DOTFILES_LAST_MODIFIED=$(vcsh foreach log -1 --date=unix --format=%cd 2>/dev/null | grep --invert-match dotfiles | sort | tail --lines 1)

  if test ${DOTFILES_LAST_MODIFIED:+x} && [ $DOTFILES_LAST_MODIFIED -ge $DESKTOP_ENVIRONMENT_LAST_MODIFIED ]; then
    $HOME/.config/scripts/tmux-desktop-environment-build-dotfiles.sh
  fi
}

# Trigger on startup if dotfiles changed while watcher was stopped
trigger

# Watch vcsh branch refs for dotfiles commits and pulls
inotifywait \
  --event close_write \
  --event moved_to \
  --exclude '/objects(/|$)' \
  --format '%w%f' \
  --monitor \
  --quiet \
  --recursive \
  $HOME/.config/vcsh/repo.d | \
  while IFS= read -r path; do
    case $path in
      */refs/heads/*.lock) ;;
      */refs/heads/*) trigger ;;
    esac
  done
