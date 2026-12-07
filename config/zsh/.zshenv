# Sourced by every zsh invocation (interactive, login, or `zsh -c`) when
# ZDOTDIR is set. Keep interactive setup in .zshrc.

if [[ -n "${CLAUDECODE:-}" || -n "${CODEX_THREAD_ID:-}" ]]; then
  setopt NO_NOMATCH NO_EQUALS SH_WORD_SPLIT
fi

export EDITOR="${EDITOR:-nvim}"

# Opt out of usage reporting in tools that honor it, such as the `skills`
# CLI and the hyperframes media-use skill.
export DO_NOT_TRACK=1

case "$(uname -s)" in
  Darwin)
    if [[ -z "${BROWSER:-}" ]] || ! command -v "$BROWSER" >/dev/null 2>&1; then
      export BROWSER="open"
    else
      export BROWSER
    fi
    ;;
  *)
    export BROWSER="${BROWSER:-zen-browser}"
    ;;
esac

if [[ -d "/opt/homebrew/bin" ]]; then
  export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
fi

if [[ -d "$HOME/.local/share/mise/shims" ]]; then
  export PATH="$HOME/.local/share/mise/shims:$PATH"
fi

# Nix's profile, which holds home-manager's commands, such as `home-manager`
# and `garden`. The system loads nix-daemon.sh only in login shells
# (/etc/profile.d on Linux) or interactive ones (/etc/zshrc on macOS); without
# this, `ssh host <command>` does not find them. The script returns early once
# it has run.
for nix_profile_script in /etc/profile.d/nix-daemon.sh /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh; do
  if [[ -r "$nix_profile_script" ]]; then
    source "$nix_profile_script"
    break
  fi
done
unset nix_profile_script

if [[ -z "${XDG_RUNTIME_DIR:-}" && -d "/run/user/$UID" ]]; then
  export XDG_RUNTIME_DIR="/run/user/$UID"
fi

if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -S "${XDG_RUNTIME_DIR:-}/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
fi

# Skip on remote sessions (ssh or herdr daemon panes, both stamp SSH_TTY):
# the terminal is on another machine, so clipboard tools should use OSC 52,
# not this machine's wayland socket.
if [[ -z "${SSH_TTY:-}" && -z "${WAYLAND_DISPLAY:-}" && -n "${XDG_RUNTIME_DIR:-}" ]]; then
  # (N) so a box with no compositor gets an empty list instead of zsh's
  # "no matches found" error on every shell startup.
  for socket in "$XDG_RUNTIME_DIR"/wayland-*(N); do
    [[ -S "$socket" ]] || continue
    export WAYLAND_DISPLAY="${socket:t}"
    break
  done
fi

# AppImage runtimes export ARGV0; zsh then rewrites argv[0] of every external
# command it runs, which makes mise shim-dispatch re-exec the AppImage
# (runaway process leak). See AppImage/AppImageKit#852.
unset ARGV0

# User-installed CLIs (uv, herdr, …). Herdr remote attach starts a
# non-interactive zsh that does not inherit the desktop PATH.
export PATH="$HOME/.local/bin:$PATH"

# OpenBrain client key for the memory hooks and `python -m agent_memory_client`.
# The file is 0600 and untracked; missing is fine (the hooks then do nothing).
if [[ -r "$HOME/.config/openbrain/client.env" ]]; then
  set -a
  source "$HOME/.config/openbrain/client.env"
  set +a
fi

# Route the native Claude Code CLI through the personal CLIProxyAPI service on
# machines that carry its host-local client key, in every shell, so `ssh host
# 'claude -p ...'` and scripts take the same route as a terminal. Machines
# without the key keep Claude Code's normal direct authentication path.
cli_proxy_api_key_file="$HOME/.config/cli-proxy-api/client-api-key"
if [[ -r "$cli_proxy_api_key_file" ]]; then
  export ANTHROPIC_BASE_URL="https://cli-proxy-api.tail630c10.ts.net"
  CLIPROXYAPI_API_KEY="$(<"$cli_proxy_api_key_file")"
  export CLIPROXYAPI_API_KEY
  ANTHROPIC_AUTH_TOKEN="$CLIPROXYAPI_API_KEY"
  export ANTHROPIC_AUTH_TOKEN
  # Claude Code turns tool search off behind a non-Anthropic base URL, which
  # loads every tool schema up front. CLIProxyAPI passes tool search through.
  export ENABLE_TOOL_SEARCH=true
  # Fill the /model picker from the proxy's /v1/models, so a model the proxy
  # serves appears without waiting for a Claude Code release that knows it.
  export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1
fi
unset cli_proxy_api_key_file

# Executor script key, for Codex and Claude Code MCP entries that send it as a
# bearer header (`bearer_token_env_var` and `Bearer ${EXECUTOR_SCRIPT_KEY}`)
# instead of an OAuth sign-in. Machines without the file export nothing.
executor_script_key_file="$HOME/.config/executor/script-api-key"
if [[ -r "$executor_script_key_file" ]]; then
  EXECUTOR_SCRIPT_KEY="$(<"$executor_script_key_file")"
  export EXECUTOR_SCRIPT_KEY
fi
unset executor_script_key_file
