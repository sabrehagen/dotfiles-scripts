# Reconnect to Libre Studios on the host
$HOME/.config/scripts/host-ssh.sh "nohup sudo --non-interactive sh -c 'nmcli connection down id \"Libre Studios\"; nmcli connection up id \"Libre Studios\"' >/dev/null 2>&1 &"
