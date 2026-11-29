# Manual test: Codex only in VS Code

1. Run `./manual-test/codex/prepare.sh` from the repository root. Open
   **this folder** (`manual-test/codex`) in VS Code and choose **Dev Containers:
   Reopen in Container**. Temporarily remove any published `codex-state` from
   `dev.containers.defaultFeatures` so it cannot override the test mount.
   Re-run `prepare.sh` after feature changes.
2. Check that `openai.chatgpt` is installed **in the Dev Container** (or use
   **Developer: Show Running Extensions**). Open a terminal there and run:

   ```sh
   test "$CODEX_HOME" = /opt/agent-state/codex && test -w "$CODEX_HOME"
   command -v codex # expected: no output on the stock image
   ```

3. Sign in from the Codex sidebar. In a **local** Codex chat (not a delegated
   cloud task), give the chat a recognizable test phrase. In the terminal,
   check that a session file appeared under `$CODEX_HOME/sessions/`. The
   workspace path can start with `/workspaces/devcontainer-features/` when
   Dev Containers mounts the Git root; that does not change which config it
   used. If Bubblewrap cannot create a namespace in Docker, skip agent shell
   commands for this test: chat persistence does not require command execution
   or approval to run outside the sandbox.
4. To test learned memories, open `config.toml` from the Codex sidebar settings
   and add `memories = true` under `[features]`. Reload the window and create a
   new local chat about a harmless, memorable project preference. Give it some
   context over several turns. Don't ask the agent to write memory files: that
   can trigger a shell approval, whereas Codex generates memories in the
   background. Switch away from the chat and let it go idle. Short sessions may
   be skipped. Confirm there is a generated memory containing the preference
   (possibly paraphrased) under `$CODEX_HOME/memories/` or
   `$CODEX_HOME/memories_v2/` **before** rebuilding. The presence of a directory
   or files alone does not show that the preference was saved.
5. Choose **Dev Containers: Rebuild Container**. Reopen the original chat from
   the Codex history and ask it to recall the phrase. Check that the memory
   file still exists, then start a different local chat and ask for the project
   preference without including its value. Record whether login also survived;
   this depends on the credential store in use.
6. Copy the prepared folder to another location and open it as a new
   devcontainer. Its Codex history and generated memories should start empty.

The test volumes are named `codex-state-manual-…`. To clean up, remove the
test containers and then delete only their exact volumes. Do not share auth
files or generated memories in test output.

## Short memory test

For the test profile only, set `min_rollout_idle_hours = 0` under `[memories]`
in `config.toml` and reload VS Code. Codex 0.171.0-alpha.13 normally waits six
hours before a chat is eligible. Starting a new local chat after the source
chat is finished triggers the background pass. Restore the original setting
afterwards. This removes the idle threshold, but does not guarantee that
extraction and consolidation finish within five minutes. A Bubblewrap error
in the consolidation worker can still prevent successful generation.

If a fresh chat cannot recall the preference before the rebuild, stop the
memory test there: there is no known-good memory to retest after rebuilding.
`phase2_workspace_diff.md` is a work file, not a completed memory. Chat
resumption after a rebuild can still pass independently.

## Observed result

With the VS Code extension's bundled Codex `0.171.0-alpha.13.2`, a local chat
was reopened after a rebuild and correctly recalled its test phrase. Docker
reused the same test volume. The separate learned-memory test did not reach
the rebuild check: the preference was not recalled in a fresh chat, and the
memory consolidation job reported `failed_invalid_artifacts`. The container
also reported Bubblewrap namespace errors; their relationship to that job was
not established.
