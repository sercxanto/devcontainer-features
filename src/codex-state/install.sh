#!/bin/sh
set -eu

state=/opt/agent-state/codex
user=${_REMOTE_USER:-root}
group=$(id -gn "$user")

# Docker seeds a fresh named volume from the image mount point, including its
# ownership and mode, so a normal non-root remote user needs no sudo.
mkdir -p "$state" /usr/local/share/codex-state
chown "$user:$group" "$state"
chmod 700 "$state"
install -m 0755 setup.sh /usr/local/share/codex-state/setup.sh
