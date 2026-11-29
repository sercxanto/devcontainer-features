#!/usr/bin/env bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
feature="$here/../../src/codex-state"
state=/opt/agent-state/codex
prefix="codex-state-test-$$"
a="$prefix-a"
b="$prefix-b"
image="$prefix:local"

cleanup() {
    docker volume rm "$a" "$b" >/dev/null 2>&1 || true
    docker image rm "$image" >/dev/null 2>&1 || true
}
trap cleanup EXIT

run() {
    local volume=$1
    shift
    docker run --rm --user "$user" --mount "type=volume,source=$volume,target=$state" \
        --env CODEX_HOME="$state" --entrypoint sh "$image" -ec "$1"
}

for base in mcr.microsoft.com/devcontainers/base:ubuntu alpine:3.20; do
    case "$base" in
        alpine:*) user=nobody ;;
        *) user=vscode ;;
    esac
    docker build -q -t "$image" --build-arg BASE_IMAGE="$base" --build-arg REMOTE_USER="$user" \
        -f "$here/Dockerfile" "$feature"
    run "$a" '
        test "$(stat -c "%u:%g %a" "$CODEX_HOME")" = "$(id -u):$(id -g) 700"
        /usr/local/share/codex-state/setup.sh
        mkdir "$CODEX_HOME/sessions" "$CODEX_HOME/memories_v2"
        printf "first chat\n" > "$CODEX_HOME/sessions/chat.jsonl"
        printf "test memory\n" > "$CODEX_HOME/memories_v2/MEMORY.md"
        printf "test config\n" > "$CODEX_HOME/config.toml.tmp"
        mv "$CODEX_HOME/config.toml.tmp" "$CODEX_HOME/config.toml"
    '
    run "$a" '
        /usr/local/share/codex-state/setup.sh
        test "$(cat "$CODEX_HOME/sessions/chat.jsonl")" = "first chat"
        test "$(cat "$CODEX_HOME/memories_v2/MEMORY.md")" = "test memory"
        test "$(cat "$CODEX_HOME/config.toml")" = "test config"
    '
    run "$b" '
        test "$(stat -c "%u:%g %a" "$CODEX_HOME")" = "$(id -u):$(id -g) 700"
        test ! -e "$CODEX_HOME/sessions"
        test ! -e "$CODEX_HOME/memories_v2"
        test ! -e "$CODEX_HOME/config.toml"
    '
    docker run --rm --user "$user" --entrypoint sh "$image" -ec '
        message=$(/usr/local/share/codex-state/setup.sh 2>&1)
        case "$message" in *"WARNING:"*"not mounted"*) ;; *) exit 1 ;; esac
    '
    if [ "$user" = vscode ]; then
        # Simulate a reused volume with a different remote UID/GID.
        docker run --rm --user root --mount "type=volume,source=$a,target=$state" \
            --entrypoint sh "$image" -ec 'chown -R 23456:23456 /opt/agent-state/codex'
        run "$a" '
            /usr/local/share/codex-state/setup.sh
            test "$(cat "$CODEX_HOME/sessions/chat.jsonl")" = "first chat"
            test -w "$CODEX_HOME/sessions/chat.jsonl"
        '
    fi
    docker volume rm "$a" "$b" >/dev/null
    printf 'PASS %s: private volume, state retained after recreation, isolated second container\n' "$base"
done
