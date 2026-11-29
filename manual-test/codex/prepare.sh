#!/bin/sh
set -eu

here=$(cd "$(dirname "$0")" && pwd)
src="$here/../../src/codex-state"
dest="$here/.devcontainer/codex-state-local"
mkdir -p "$dest"
cp -R "$src/." "$dest/"
# Use a different prefix so testing never opens a published feature's volume.
sed 's/"source": "codex-state-/"source": "codex-state-manual-/' \
    "$src/devcontainer-feature.json" > "$dest/devcontainer-feature.json"
