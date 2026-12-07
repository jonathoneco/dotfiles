# Secrets Directory

Everything in this directory except this README is gitignored (`.gitignore:15`).
Secret *values* never live in the repo; what lives here is the shape of each
file and where the real one belongs on a machine.

## `secrets/tailscale.env`

Tailscale auth key for auto-login. Generate one at
https://login.tailscale.com/admin/settings/keys.

```sh
TS_AUTHKEY=tskey-auth-...
```

## `~/.config/openbrain/client.env`

Not in this directory — the OpenBrain memory client reads its key from its own
runtime path, never from a repo. Mode 0600, in `~/.config/openbrain/`:

```sh
OPENBRAIN_KEY=...                 # the shared MCP_ACCESS_KEY value
OPENBRAIN_URL=https://<project>.supabase.co/functions/v1/agent-memory
OPENBRAIN_WORKSPACE_ID=openbrain  # the Edge Function hard-filters on this
```

`config/zsh/.zshenv` sources it when present, so terminal sessions carry
`OPENBRAIN_KEY`. The three `~/.claude/hooks/openbrain-*.sh` hooks read it
directly. With no key anywhere every hook exits 0 and does nothing, so a
machine without OpenBrain is never broken by them — it just has no memory.

An optional `~/.config/openbrain/recall-gate.json` tunes which prompts earn a
recall: `{"allow_roots": ["~/src"], "keywords": [...], "min_words": 8}`.

The hooks also need `~/src/openbrain` checked out, since they are symlinks into
`integrations/agent-memory-client/`. `bootstrap.sh` warns when it is missing.

## `~/.config/cli-proxy-api/client-api-key`

Not in this directory. This mode-`0600` file contains the client key for Jon's
tailnet-only CLIProxyAPI service on `garden-pop`. When it exists, Zsh exports
`ANTHROPIC_BASE_URL` and reads this key into `ANTHROPIC_AUTH_TOKEN`, so the
ordinary native `claude` command uses the multi-account proxy. Zsh also turns on
`CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY`, so the `/model` picker lists the
models the proxy serves. A machine without the file keeps Claude Code's direct
authentication behavior.

The same file is exported as `CLIPROXYAPI_API_KEY` for shell clients. On
machines carrying the key, `bootstrap.sh` selects the `cliproxyapi` provider in
the machine-local `~/.codex/config.toml`. Codex's command-backed authentication
reads the key file directly, so terminal Codex and local desktop Codex sessions
use the same provider even when the desktop app does not inherit the shell
environment. The key itself never enters the config file.

For a one-off direct Codex CLI session on a configured machine:

```sh
codex --config model_provider='"openai"'
```

For a one-off direct Claude session on a configured machine:

```sh
env -u ANTHROPIC_BASE_URL -u ANTHROPIC_AUTH_TOKEN claude
```

## `~/.config/executor/script-api-key`

Not in this directory. This mode-`0600` file holds the host's Executor script
key (home's `facts/executor/deployment.md`, Executor CLI). It acts as Jon across
his Executor account; the toolkit URL a client calls is what limits it. When it exists,
Zsh exports it as `EXECUTOR_SCRIPT_KEY`. A Codex or Claude Code MCP entry for an
Executor toolkit can then send it as a bearer header instead of an OAuth
sign-in, which lapses with no refresh token:

```toml
# ~/.codex/config.toml (machine-local)
[mcp_servers.executor-base]
url = "https://executor.tail630c10.ts.net/mcp/toolkits/base"
bearer_token_env_var = "EXECUTOR_SCRIPT_KEY"
```

```json
// ~/.claude.json, via `claude mcp add-json`
{"type": "http", "url": "https://executor.tail630c10.ts.net/mcp/toolkits/base",
 "headers": {"Authorization": "Bearer ${EXECUTOR_SCRIPT_KEY}"}}
```

T3 Code does not start from a login shell, so a host whose T3 agents use these
entries also passes the key to `t3code.service` (home's
`facts/executor/deployment.md` names the hosts and the drop-in).

## Rules

- Never commit a real secret; keep `chmod 600` on every one of these files.
- A new machine gets these by hand — from the password manager, or copied from
  a machine that already has them.
- Rotate keys periodically.
