#!/bin/sh

eval "$(selkies gpu-probe 2>/dev/null)"

GPU_ARGS=
if [ ${SELKIES_GPU_ACCELERATED:-false} = true ] && [ -e ${SELKIES_GPU_RENDER_NODE:-/nonexistent} ]; then
  GPU_ARGS="-glamor -dri $SELKIES_GPU_RENDER_NODE"
fi

exec xinit $HOME/.xinitrc -- /opt/selkies/libexec/selkies/Xvfb $DESKTOP_ENVIRONMENT_X_DISPLAY \
  +extension COMPOSITE \
  +extension DAMAGE \
  +extension GLX \
  +extension MIT-SHM \
  +extension RANDR \
  +extension RENDER \
  +extension XFIXES \
  +extension XTEST \
  +render \
  -dpms \
  -nolisten tcp \
  -s 0 \
  -screen 0 1920x1080x24 \
  $GPU_ARGS
