#!/bin/sh

# Rotate wallpaper every 6 hours
while true; do
  sleep 21600
  $HOME/.config/scripts/wal.sh
done
