#!/bin/sh
set -u

state=/opt/agent-state/codex
warn() { printf '[codex-state] WARNING: %s\n' "$*" >&2; }

# Only repair the actual volume, not the image directory under it. This hook
# runs once per container creation, never on every start.
if ! awk -v path="$state" '$5 == path { found = 1 } END { exit !found }' /proc/self/mountinfo; then
    warn "$state is not mounted; Codex state will not survive a rebuild"
    exit 0
fi

uid=$(id -u)
gid=$(id -g)
owner=$(stat -c '%u:%g' "$state" 2>/dev/null)
if [ "$owner" != "$uid:$gid" ]; then
    # UID/GID may change on Linux (Dev Containers remapping) or after an
    # image change. Don't dereference symlinks in the persisted state.
    if [ "$uid" -eq 0 ]; then
        chown -hRP "$uid:$gid" "$state" || warn "could not repair volume ownership"
    elif command -v sudo >/dev/null 2>&1; then
        sudo -n chown -hRP "$uid:$gid" "$state" || warn "could not repair volume ownership"
    fi
fi

if [ "$(stat -c '%u:%g' "$state" 2>/dev/null)" != "$uid:$gid" ] || ! chmod 700 "$state" || [ ! -w "$state" ]; then
    warn "$state is not writable and private for uid:gid $uid:$gid; check volume ownership"
fi
exit 0
