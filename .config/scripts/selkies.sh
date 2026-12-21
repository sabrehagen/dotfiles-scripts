#!/bin/sh

ENABLE_RESIZE=false
if [ $DESKTOP_ENVIRONMENT_X_HEADLESS = 1 ] || [ ! -w /dev/tty$DESKTOP_ENVIRONMENT_X_TTY ]; then
  ENABLE_RESIZE=true
fi

exec selkies \
  --enable-basic-auth false \
  --enable-resize $ENABLE_RESIZE \
  "$@"
