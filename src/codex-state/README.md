# Codex state (`codex-state`)

Keeps **local Codex chats and settings** across rebuilds of the same dev
container. Each devcontainer gets its own named Docker volume. Chat resumption
after a rebuild was verified with the official VS Code extension's bundled
Codex executable; a separate CLI installation is optional.

## Usage

After publishing, add this to your VS Code user `settings.json` to use it in
devcontainers without editing their repositories:

```jsonc
"dev.containers.defaultExtensions": ["openai.chatgpt"],
"dev.containers.defaultFeatures": {
    "ghcr.io/sercxanto/devcontainer-features/codex-state:0": {}
}
```

For a single project, put the same feature entry under `features` and
`"extensions": ["openai.chatgpt"]` under `customizations.vscode` in its
`devcontainer.json`. Install the extension in the **Dev Container**, not just
on the host. The feature itself does not install or configure the extension.

**Chats and memories are different.** Chats can be reopened from the history.
[Codex Memories](https://developers.openai.com/codex/customization/memories)
must be enabled separately; to opt in, add `memories = true` under `[features]`
in Codex's `config.toml`. The volume retains any generated memory files, but
generation and recall in a fresh chat were not verified in the manual test.
Put instructions that must always apply in `AGENTS.md`.

## What persists

The feature sets `CODEX_HOME=/opt/agent-state/codex` and mounts
`codex-state-${devcontainerId}` there. This keeps the whole Codex home together,
including the default SQLite state, session logs, generated memories, user
config, and `auth.json` when file-based login is used. A system keyring or
state explicitly redirected outside `CODEX_HOME` (e.g. via `CODEX_SQLITE_HOME`
or `sqlite_home`) is outside this volume. Existing `~/.codex` is not migrated;
the first use of the new home starts fresh.

The volume is local to the Docker host. The same devcontainer ID reuses it
after a rebuild; a different workspace/configuration ID gets a new volume.
Moving the workspace or deleting its volume can make the old history
unavailable. No state is added to `shared-agent-config`. File-based login is
readable by processes running as the container user, so only sign in to
containers you trust.

Docker seeds a fresh volume with the remote user's ownership and mode `0700`.
If the remote UID/GID changes, the create hook attempts to repair ownership
as root or with passwordless `sudo`. Without either, it warns instead of
blocking container creation; use a consistent UID/GID or have an administrator
correct ownership of that volume. No packages are installed by the feature.

See [the manual VS Code test](../../manual-test/codex/) for the real login,
chat resume and memory checks.
