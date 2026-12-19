PRIVATE_KEY_PATH=$HOME/.ssh/desktop-environment-host-access

# Connect to host using authorized ssh key
ssh -X -i $PRIVATE_KEY_PATH ${DESKTOP_ENVIRONMENT_HOST_USER-$USER}@$($HOME/.config/scripts/host-ip.sh) "$@"
