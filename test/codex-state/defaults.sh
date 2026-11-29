#!/bin/sh
set -e

test "$CODEX_HOME" = /opt/agent-state/codex
awk -v path="$CODEX_HOME" '$5 == path { found = 1 } END { exit !found }' /proc/self/mountinfo
test "$(stat -c '%u:%g %a' "$CODEX_HOME")" = "$(id -u):$(id -g) 700"
probe=$(mktemp "$CODEX_HOME/harness.XXXXXX")
rm "$probe"
printf 'PASS codex-state: manifest mounts a private, writable CODEX_HOME\n'
