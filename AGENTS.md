# Dotfiles

GNU Stow-managed configs, deployed to two machines: EndeavourOS (Arch) / Sway and macOS. `bootstrap.sh` branches on `OS_TYPE` for platform-specific packages. The Sway side (window manager, bar, compositor daemons) has no macOS equivalent; the Mac side instead uses AeroSpace (WM), Alfred (launcher/workflows), and Marta (file manager) — see the Config Registry and the macOS section below for how those wire up.

`./bootstrap.sh` is the re-run entry point: re-runnable, applies stow plus the things stow can't handle (per-file systemd user unit symlinks and native agent skill directory symlinks). `install.sh` is the fresh-machine installer: it clones the repo, installs system/CLI packages for the chosen profile, then stows. Run `install.sh` once on a new machine; run `bootstrap.sh` afterward (and on every machine whenever config changes) to re-apply links.

## Stow Packages

| Package | Source | Target | Contents |
|---|---|---|---|
| config | `config/` | `~/.config/` | app configs (sway, nvim, tmux, zsh, foot, ghostty, waybar, herdr, aerospace, kanata, etc.) — see the Config Registry for the full list |
| bin | `bin/` | `~/.local/bin/` | user scripts (tmux-sessionizer, system-maintenance, aerospace-*, etc.) |
| home | `home/` | `~/` | .agents/, .claude/, .codex/, .pi/, .zshenv, .fzfrc |
| applications | `applications/` | `~/.local/share/applications/` | .desktop files (handy, keymapp) |
| marta | `marta/` | `~/` | macOS only. Marta config under `~/Library/Application Support/org.yanex.marta/` |
| system-bin | `system-bin/` | `~/.local/bin/` | Linux only. 4 system scripts, stowed by `bootstrap.sh` with no sudo |
| etc | `etc/` | `/etc/` | environment.d overrides, qt6 env, a profile.d script (requires sudo stow); also carries `etc/kmonad/laptop.kbd`, kept tracked but superseded by the `kanata` config package; TLP via drop-in copy (see below) |
| secrets | `secrets/` | `~/.local/secrets/` | stowed by `bootstrap.sh`; only `README.md` is tracked, everything else is gitignored. zsh sources `~/.local/secrets/secrets.env` if present |

## Non-stow symlinks (handled by `bootstrap.sh`)

| Symlink | Target | Why not stow |
|---|---|---|
| `~/.config/systemd/user/*.service` | `dotfiles/config/systemd/user/*.service` | `~/.config/systemd/user/` is a real directory systemd manages alongside `*.target.wants/` symlinks; full-directory stow would conflict. Bootstrap iterates the dotfiles source and creates per-file symlinks. |
| `~/.claude/settings.json` | `dotfiles/home/.claude/settings.json` | A real file, not a link: `/model` writes the default model into it, and that choice is per machine. Bootstrap step 5f seeds it once and, on every run, overwrites each repo-owned top-level key while leaving `model` alone; the repo copy carries no `model` key. `validate.sh --deployed` reports drift on the repo-owned keys. |
| `~/.claude/skills` | `dotfiles/home/.claude/skills` | `~/.claude/` is a real runtime directory (auth, projects, prompts) stow can't fold; only the skills link is dotfile-tracked. It leads on through `home/.agents/skills` to `~/src/home/.agents/skills`. Pi reads the same folder via its `settings.json`. |
| `~/.claude/agents`, `~/.codex/agents` | `dotfiles/home/.claude/agents`, `dotfiles/home/.codex/agents` | Same reason as the skills link (step 5). They lead on to `~/src/home/subagents/claude` and `~/src/home/subagents/codex`, one subagent format per harness. |
| `/etc/NetworkManager/conf.d/10-dns-systemd-resolved.conf` | `dotfiles/share/networkmanager/10-dns-systemd-resolved.conf` | Copied by bootstrap so NetworkManager feeds DNS into `systemd-resolved`; bootstrap also enables `systemd-resolved` and points `/etc/resolv.conf` at the resolved stub for Tailscale compatibility. Arch only. |
| `/etc/systemd/resolved.conf.d/90-garden-pad-no-multicast.conf` | `dotfiles/share/systemd-resolved/90-garden-pad-no-multicast.conf` | garden-pad only. Jon installs this root-owned drop-in by hand to turn off LLMNR and mDNS; it is not part of bootstrap. |
| `~/.config/herdr/plugins/config/sessionizer/config.toml` | `dotfiles/share/herdr/sessionizer.toml` | Herdr owns `~/.config/herdr/plugins/` for installed plugin code and runtime state, so bootstrap installs Sessionizer and links only its managed config. |
| `~/Library/LaunchAgents/com.dotfiles.claude-theme.plist` | written by `bootstrap.sh` step 3b | macOS only. launchd paths cannot use `~`, so bootstrap writes the plist with `$HOME` expanded, reloads the agent when the content changes, and loads it when it is missing. The agent logs to `~/Library/Logs/dotfiles/claude-theme.log`. |
| `/etc/tlp.d/99-dotfiles.conf` | `dotfiles/share/tlp/99-dotfiles.conf` | Pacman owns `/etc/tlp.conf`; drop-in is copied (not symlinked) so TLP does not depend on `$HOME` at boot. |
| `/etc/tlp.d/zzz-dotfiles-saver.conf` | `dotfiles/share/tlp/zzz-dotfiles-saver.conf` | Optional overlay; `bin/tlp-profile saver` installs it (USB autosuspend). Removed by `tlp-profile daily`. |

## macOS

Most of this doc (the Config Registry's "Linux only" rows, the Dependency Graph, systemd units, and "Script Locations") describes the Sway/EndeavourOS machine. On macOS, `bootstrap.sh`'s darwin branch skips sway, waybar, foot, uwsm, environment.d, systemd, way-displays, and system-bin entirely, and instead:

- Stows `marta` (file manager) to `~/Library/Application Support/org.yanex.marta/`.
- Links each `config/alfred/workflows/*` entry into `~/Library/Application Support/Alfred/Alfred.alfredpreferences/workflows/` (not stowed — Alfred owns that directory and stow's tree-folding would conflict with its own writes).
- Writes and loads the `com.dotfiles.claude-theme` launch agent (step 3b), which keeps Claude Code's colors in step with the macOS appearance.
- Stows the `config` package as usual, which covers `aerospace` (window manager, the Sway equivalent) and `kanata` (key remapping).
- `bin/` also carries Mac-only scripts: `aerospace-alfred-windows`, `aerospace-focus-or-launch`, `aerospace-scratch-note`, `aerospace-summon-wispr-flow`, `aerospace-workspace-cycle`, `appearance-listener`, `ghostty-theme`, `macos-screenshot`, `wispr-flow-position-status`. They no-op or are simply unused on Linux.

## Agent harness

**Canonical rules:** `home/.agents/AGENTS.md` — the single global rules file, a link to `rules/global.md` in the sibling `~/src/home` checkout, which that repo's `scripts/build-rules` builds from its `rules/core.md` and `rules/personal.md`. Rules are edited there, through a home PR. Every harness surface is a symlink to it, so there is one copy and no forks: `home/.claude/CLAUDE.md`, `home/.codex/AGENTS.md`, and `home/.pi/agent/AGENTS.md`. `validate.sh` fails if any of them stops being a resolving symlink, or if `home/.agents/AGENTS.md` reads any other target. Giving one harness its own file means deliberately breaking its symlink.

**Global skills:** every skill lives in `~/src/home/.agents/skills`. `home/.agents/skills` is one link to it, which Codex reads at `~/.agents/skills`, and `home/.claude/skills` links to that for Claude Code (bootstrap step 5) and Pi. `~/src/home` is a prerequisite; bootstrap step 4b restores its pinned third-party skills. `docs/agent-skills.md` has the links and the restore.

**Plugins:** `home/.claude/settings.json` turns on pstack and the Pocock skills and pins their marketplaces (`cursor/plugins` and `mattpocock/skills`) to one ref each. Bootstrap step 5g reads that pin and installs both plugins for Claude Code and Codex, moving any host on another version onto it. Change the version only there; `docs/agent-skills.md` has the details.

**Subagents:** `~/src/home/subagents/` holds them, one format per harness; the `~/.claude/agents` and `~/.codex/agents` links above load them.

**Per-repo project skills:** live in each project repo (e.g. Wrangle's `.agents/skills/`), never here.

**OpenBrain memory:** the hook wired in `home/.claude/settings.json` for OpenBrain is `UserPromptSubmit` → `openbrain-user-prompt-submit.sh` (recall). It lives at `home/.claude/hooks/openbrain-user-prompt-submit.sh`, a symlink into `~/src/openbrain/integrations/agent-memory-client/hooks/claude-code/`. The repo carries the wiring and the pointers; the client code comes with that clone and the key is machine-local at `~/.config/openbrain/client.env` (see `secrets/README.md`). `bootstrap.sh` step 5e reports either one missing, and `validate.sh` fails on the dangling symlinks a missing clone leaves behind. Runs on the Mac and garden-pad. Codex gets prompt recall and recall after compaction from the clone's `hooks/codex/` set, merged into `~/.codex/hooks.json` by bootstrap step 5c' and trusted by bootstrap for the repo-owned wrappers. Bootstrap also removes retired OpenBrain session-end and pre-compaction entries on re-run. Codex runs a hook only once approved, and pins the approval as a hash of the hook's config entry, so any edit to an entry silently stops that hook; bootstrap step 5c'' writes the pin for the hooks the repos own (the guardrail, the OpenBrain wrappers, Wrangle's guard and reminder engine), and anything else keeps the `/hooks` approval. The hooks are the global half; the OpenBrain MCP servers are not stowed. `open-brain` (capture, search) is added at user scope by hand with `claude mcp add --scope user`, and the tasks/projects servers stay local to the personal-agent checkout — the split and the command are in `personal-agent/knowledge/personal-agent/systems/openbrain.md`.

**Other Claude Code hooks:** `home/.claude/settings.json` also wires `git-guardrail.sh` (`PreToolUse` on `Bash`, blocks destructive git commands), `watch-bg-guard.sh` (`PreToolUse` on `Bash`, blocks starting a lane watcher, `watch-lanes.sh` or `sandlot-watch*.sh`, with `&`, `nohup`, `setsid` or `disown`, since a watcher the shell detaches never wakes the session when it exits; it starts through the Bash tool's `run_in_background`), and `herdr-agent-state.sh` (`SessionStart`, reports agent state to Herdr). `validate.sh` has a guardrail test table covering both guards.

**Working mode:** Bootstrap step 5c''' removes the retired working-mode entries (any command naming `/mode/hooks/mode.py`) from `~/.codex/hooks.json`.

**Codex policy:** `home/.codex/rules/default.rules` is a hand-written seed, deployed seed-if-absent by bootstrap (never overwrites a machine's live file; excluded from stow via `.stow-local-ignore`).

## Config Registry

The Validation column is a manual command to run after editing that app's config, not a step `validate.sh` runs on its own — see "Agent Workflow Rules" below for what `validate.sh` actually checks.

| App | Config Path | Validation | Depends On | Packages |
|---|---|---|---|---|
| sway | `config/sway/` | `sway -C` | environment.d, foot, waybar, way-displays | Linux only. sway swayidle swaylock fuzzel mako |
| way-displays | `config/way-displays/` | manual YAML parse | — | Linux only. way-displays |
| nvim | `config/nvim/` | `nvim --headless +'qa!'` | mise (PATH shims) | neovim git ripgrep fd |
| tmux | `config/tmux/` | — | zsh | tmux git fzf |
| zsh | `config/zsh/` | `zsh -n .zshrc` | starship, mise, environment.d | zsh starship mise zoxide fzf eza bat |
| foot | `config/foot/` | — | — | Linux only. foot |
| ghostty | `config/ghostty/` | `ghostty +validate-config` | foot (Linux); default terminal on macOS | ghostty |
| waybar | `config/waybar/` | — | sway | Linux only. waybar brightnessctl pavucontrol |
| starship | `config/starship.toml` | TOML parse | — | starship |
| mise | `config/mise/` | TOML parse | — | mise |
| alacritty | `config/alacritty/` | — | imports `~/.config/omarchy/current/theme/...`, a path that exists only on an Omarchy Linux install, not on this repo's Mac or vanilla-Arch machines | alacritty |
| kitty | `config/kitty/` | — | same omarchy theme import as alacritty; `bin/launch-note` still execs kitty | kitty |
| ranger | `config/ranger/` | — | — | ranger |
| zathura | `config/zathura/` | — | — | zathura |
| environment.d | `config/environment.d/` | — | — | Linux only. systemd |
| fastfetch | `config/fastfetch/` | — | calls `omarchy-version` in its ASCII-art config, same caveat as alacritty/kitty | fastfetch |
| fontconfig | `config/fontconfig/` | — | — | fontconfig |
| uwsm | `config/uwsm/` | — | sway | Linux only. uwsm |
| systemd-user | `config/systemd/user/` | manual `systemd-analyze --user verify <unit>` | mise (PATH for service `Environment=`) | Linux only. systemd |
| herdr | `config/herdr/config.toml` | TOML parse | sessionizer plugin config in `share/herdr/` | herdr bun fzf |
| lazygit | `config/lazygit/config.yml` | manual YAML parse | `bin/osc52copy` | lazygit |
| aerospace | `config/aerospace/aerospace.toml` | TOML parse (`validate.sh`) | — | macOS only. aerospace |
| alfred | `config/alfred/workflows/` | — | linked into `~/Library/Application Support/Alfred/...` by `bootstrap.sh`, not stowed | macOS only. Alfred (paid license) |
| kanata | `config/kanata/kanata.kbd` | `kanata --check` (`validate.sh`) | — | kanata |
| cmux | `config/cmux/` | — | `CMUX_REAL_ZDOTDIR` in zsh | cmux |
| agent-dashboard | `config/agent-dashboard/` | — | — | — |
| nix | — (lives in `~/src/nix`) | — | Home Manager in `~/src/nix` owns `~/.config/nix/` as a real folder (`nix.conf`, plus garden-pad's `github-token.conf`). Keep nix files out of `config/`: Stow would link anything under `config/nix/` back into `~/.config/nix` | nix |
| opencode | `config/opencode/` | — | — | opencode |
| tmux-sessionizer | `config/tmux-sessionizer/` | — | tmux | — |
| wireplumber | `config/wireplumber/` | — | — | Linux only. wireplumber |
| codex-flags.conf | `config/codex-flags.conf` | — | loose file, not a directory | — |
| mimeapps.list | `config/mimeapps.list` | — | loose file, not a directory | Linux only. |

`config/lazygit/config.yml` routes copies through `bin/osc52copy`, which hands
the text to `tmux set-buffer -w` so it reaches the outer terminal over OSC 52.
Direct escape sequences do not escape a `display-popup`, which is where lazygit
usually runs.

Ghostty's `theme` line in `config/ghostty/config.ghostty` is the persisted
selection. Herdr's `prefix+t` opens `bin/ghostty-theme`, which offers only
supported choices from `config/theme-families/*.json`. Each family declares a
pinned native Neovim plugin, variants, terminal palette and Herdr role snapshots,
and an optional adaptive light/dark pair. Dark-only families use `adaptive: null`.
`ghostty-theme --compile` generates checked-in
`config/ghostty/themes/dotfiles-*` files. `--check` rejects stale assets,
duplicate eight-color signatures, missing native adapters, and lockfile drift.
The native plugin palette governs the terminal colors. Cursor and terminal
selection roles are mapped explicitly in the manifest. Each variant also holds
all supported Herdr fields in `herdr`. The adapter reads native palette,
highlight, and status-line roles to produce these values. The native normal-mode
lualine pair supplies Herdr's accent and accent text. Providers without a shipped
lualine module use their native StatusLine pair, including reverse styles.
Herdr active and selection rows use native backgrounds. Muted text, separators,
and status colors use native foreground roles. `surface_dim` is a separator
foreground. It is not a background shade. Transparent panel, sidebar, and
surface0 backgrounds stay `reset`. Other roles do not use RGB blends or a fixed
terminal-slot accent. Missing provider roles explicitly reuse a named native
role in the adapter.

The picker has Favorites, Adaptive, Dark, Light and All tabs. Tab moves forward
and Shift-Tab moves backward. Favorites retain their stored values but list only
supported choices. An unmanaged current selection appears as a current-only row
in All and remains the cancellation baseline. Focus publishes a small atomic
request without waiting for app reloads. The parent applies the latest choice
after the highlight settles for 60 ms. New focus requests replace pending ones;
an active reload finishes before the next preview starts. Enter applies the
exact selected row if needed and keeps it. Escape discards pending requests,
finishes any active reload, and restores the original theme value and exact
Herdr bytes before returning. No palette-writing worker survives the picker.
The picker saves its rollback state before any preview write. Opening the
picker does not reconcile Herdr outside that transaction. Favorites persist
independently of cancellation.
Successful Herdr reload replies stay off the picker screen. A failed or partial
reload rejects the selection and leaves its diagnostics visible.
One host lock excludes other pickers. A journal under the XDG state directory
restores an interrupted preview on the next command after a crash. External
edits to the theme line or Herdr file stop recovery and remain intact. Ghostty's
signals have no acknowledgement; app repaint is ordered, not simultaneous.

`ghostty-theme --reconcile` writes the derived Herdr theme during bootstrap.
Herdr uses its existing adaptive appearance switching. Neovim queries the
attached terminal's foreground, background and ANSI slots 1–6 on startup and
focus. An exact catalog match loads that family's native adapter under
`config/nvim/lua/config/theme_families/`. This also works over SSH without a
shared selection file. Unknown palettes use the existing terminal-derived
mini.hues scheme with a notice. A missing native plugin reports an error and
keeps the previous scheme. Native lualine colors rebuild after `User
ThemeApplied`. A variant can name its own shipped lualine module. If the
provider has none, mode colors come from its checked native terminal palette.
`:ThemeRefresh` requests a manual refresh. OSC replies carry no
request identifier, so a palette change during collection can produce a mixed
reply set until the next refresh.

Claude Code uses `"theme": "custom:dotfiles"`. Its custom themes have one fixed
color set and no automatic light/dark mode, so `ghostty-theme --claude-sync`
writes `~/.claude/themes/dotfiles.json` for the current theme line and macOS
appearance and copies it to garden-pad over SSH. Picker commits on macOS run
it, and bootstrap's `com.dotfiles.claude-theme` launch agent runs it through
`bin/appearance-listener` at login, on wake, and whenever the effective
appearance changes. Automatic sunrise and sunset flips post no
`AppleInterfaceThemeChangedNotification` to a background process, so the
listener observes `NSApplication.effectiveAppearance`. The agent log records
each run and its reason. Running sessions reload the file. The base is the variant's
`light-ansi` or `dark-ansi` theme, so colored roles use the native terminal
palette. Text, grey, border, selection and panel roles take the terminal
foreground and background and the variant's Herdr roles, because ANSI bases
put them on slots that light palettes reuse for the background. A failed copy
is reported on stderr and leaves garden-pad's previous file in place.
Theme sync does not reach Hermes clients. A design that needs a forked Hermes
client is out of scope: the feature is left out rather than kept on a fork, so
a theme change must work with unmodified Hermes.

| Supported family | Fixed variants | Adaptive pair |
|---|---|---|
| Everforest | Dark Hard, Light Medium | Dark Hard / Light Medium |
| TokyoNight | Night, Storm, Moon, Day | Night / Day |
| Catppuccin | Mocha, Macchiato, Frappé, Latte | Mocha / Latte |
| Rosé Pine | Main, Moon, Dawn | Main / Dawn |
| Kanagawa | Wave, Dragon, Lotus | Wave / Lotus |
| Gruvbox | Dark, Light | Dark / Light |
| Melange | Dark, Light | Dark / Light |
| Nord | Dark | None |
| Solarized | Dark, Light | Dark / Light |
| One Dark | Dark, Darker, Light | Dark / Light |
| Dracula | Dark | None |
| Nightfox | Carbonfox, Dawnfox, Dayfox, Duskfox, Nightfox, Nordfox, Terafox | Nightfox / Dayfox |
| GitHub | Dark Default, Light Default, Dark Dimmed | Dark Default / Light Default |
| Sonokai | Default, Atlantis, Andromeda, Shusia, Maia, Espresso | None |
| Ayu | Dark, Mirage, Light | Dark / Light |
| Zenbones | Dark, Light | Dark / Light |
| Gruvbox Material | Dark, Light, both Medium with Material foreground | Dark / Light |
| Edge | Dark, Aura, Neon, Light | Dark / Light |

Zenbones uses the provider's generated compatibility theme and shipped lualine
tables. It does not require Lush at runtime. The adapter keeps the native colors
and clears the Normal and NormalFloat backgrounds for transparency.

Add a family with one manifest and one native adapter. The adapter's `palette()`
returns native terminal roles after `apply()`. Its `herdr(variant, spec)`
returns the complete native-backed Herdr role table. `config.theme_native`
provides the shared native status-line loader and resolved highlight readers.
Install the pinned plugin under
its family ID. Run `nvim --headless -u NONE -l scripts/theme-native.lua <family>
--write` on garden-pad to snapshot the native colors, then run
`ghostty-theme --compile`. Without `--write`, the snapshot command checks native
terminal and Herdr parity and transparency. Add literal syntax, diagnostic, and
native status-line expectations to `tests/theme-families.lua`. Add independent
native Herdr role expectations to `tests/theme-herdr.json`.

Run `python3 tests/theme-picker.py` and
`XDG_CONFIG_HOME="$PWD/config" THEME_TEST_ROOT="$PWD" nvim --headless -u NONE -l
tests/theme-families.lua` on garden-pad. The native check compares all supported
variants'
foreground, background, ANSI colors, syntax and diagnostic highlights,
transparency, and lualine through changes between families and variants.
`./validate.sh` checks catalog and asset consistency. Run
`python3 tests/theme-render.py <output-directory>` on garden-pad to check the
installed Herdr binary in an isolated server and client. It records the binary
hash and terminal output, and checks native accent pairs, active and selected
row backgrounds, and separator foregrounds for fixed and adaptive appearances. These checks prove
emitted colors, not the appearance of an inaccessible live Mac screen.

fzf uses its `base16` scheme, including when the picker starts without the managed
options file. The real fzf regression loads `home/.fzfrc` and rejects fixed
256-color and RGB escapes. The prompt retains its ANSI color-role assignments.
Bat uses its generic ANSI syntax theme. These consumers share the terminal
palette without reproducing the family's native syntax or UI role assignments.
Herdr has no separate native selection-foreground field; selected labels retain
its text and status roles. The render report records selection contrast from
the emitted opaque RGB pair. Native TokyoNight Day, Catppuccin Latte, GitHub Dark
Dimmed, and Solarized selections fall below 4.5:1 with Herdr's text role.
The GitHub adapter sets the provider's blend background before reading each
palette and supplies those native values through the provider's spec overrides.
The provider shares its blend background between cached variants. Native and terminal selection colors remain
stable across light and dark switches.
foot, cmux pane borders, tmux's Rosé Pine status theme,
and Sway keep their own colors.

### Systemd user units

The `config/systemd/user/` directory holds tracked user units (`.service`, `.timer`, `.target`). They are symlinked into `~/.config/systemd/user/` by `bootstrap.sh` (per-file, not full-directory — see "Non-stow symlinks" above).

Pattern for adding a new unit:
1. Write the unit at `config/systemd/user/<name>.service`.
2. Run `./bootstrap.sh` (creates the symlink + reloads systemd).
3. Enable + start: `systemctl --user enable --now <name>.service`.

Currently tracked:
- `autotiling.service`
- `openbrain-mcp.service` — runs `~/src/openbrain/bin/serve`, which starts a local Supabase stack. OpenBrain's memory client now points at hosted Supabase (`secrets/README.md`, `personal-agent/knowledge/personal-agent/systems/openbrain.md`), so whether this unit is still enabled on any machine is unverified from this repo — check the machine before relying on it.
- `swayfader.service`
- `way-displays.service`
- `sway-session.target`

## Dependency Graph

```
environment.d/  (common.conf: PATH, XDG, DOTFILES, MOZ_ENABLE_WAYLAND; fcitx.conf: input method env)
├── sway/config
│   ├── config.d/*  (default, autostart_applications, input, output, theme, application_defaults, scratchpad)
│   ├── scripts/*   (power_menu, display_layout_editor, window_switcher, etc.)
│   ├── foot        (default terminal, runs as server)
│   ├── waybar      (status bar, launched on sway start)
│   └── mako / swayosd / swayidle / swaylock
├── way-displays/cfg.yaml  (output management daemon, independent of sway)
├── zsh/.zshrc  (sources in order:)
│   ├── config/shell      (history, completion, colors)
│   ├── config/aliases
│   ├── config/functions
│   ├── config/prompt     → starship init
│   ├── config/envs       → sources ~/.local/secrets/secrets.env
│   ├── config/init       → mise activate, zoxide init, fzf
│   └── config/bindings   (interactive only)
├── tmux/tmux.conf
│   ├── config/options.conf      (default-shell = zsh)
│   ├── config/keybindings.conf
│   └── config/plugins.conf      (TPM: tmux-yank, rose-pine; tmux-fzf-url is commented out, replaced by `bin/tmux-open`)
└── nvim/init.lua
    ├── lua/config/  (options, keymaps, autocmds, helpers, health, icons, snippets)
    └── lua/plugins/ (one spec file per plugin/group, auto-discovered by lazy.nvim)
```

## Agent Workflow Rules

| After editing | Run |
|---|---|
| sway configs | `sway -C` (or `sway --validate`) |
| shell scripts | `shellcheck -x <file>` |
| zsh config files | `zsh -n <file>` |
| nvim lua files | `nvim --headless +'qa!'` |
| TOML files | `python3 -c "import tomllib; tomllib.load(open('<file>','rb'))"` |
| any config | `./validate.sh` (runs shellcheck, config parses/loads, and the harness symlink checks; it does not run a YAML parse or `systemd-analyze` step) |

- Never edit files in `secrets/`
- Stow dry-run: `stow --no --verbose <package>` (from repo root)
- `config/` maps to `~/.config/` via stow
- `bin/` maps to `~/.local/bin/` via stow
- Run `./validate.sh` before committing. `.githooks/pre-commit` (tracked) runs it automatically once `core.hooksPath` is set to `.githooks` — `install.sh` sets that when `.githooks/` exists; on a checkout that only ever ran `bootstrap.sh`, set it once by hand with `git config core.hooksPath .githooks`.
- Git exports `GIT_DIR` and `GIT_INDEX_FILE` to a hook, and they win over `git -C <path>` and the current folder. A hook that runs git against another repository acts on the committing repository instead: a `git init` in a temp folder re-initializes this repo's `.git` with `core.bare=true`, and git in the main checkout then fails with "this operation must be run in a work tree" until `git config core.bare false`. In a hook, unset `GIT_DIR`, `GIT_INDEX_FILE`, `GIT_WORK_TREE` and `GIT_PREFIX` before any git command aimed at another repository, and after any step that needs the staged index, such as `git checkout-index`.

## Script Locations

| Directory | Target | Notes |
|---|---|---|
| `bin/` | `~/.local/bin/` | User scripts, no .sh extension, detect by shebang |
| `system-bin/` | `~/.local/bin/` | Linux only. System scripts, stowed by `bootstrap.sh` with no sudo |
| `config/sway/scripts/` | `~/.config/sway/scripts/` | Sway helpers (.sh + swayfader.py) |
| `config/waybar/scripts/` | `~/.config/waybar/scripts/` | keyhint.sh |

All shell scripts must pass `shellcheck -x`.

## File Structure

```
dotfiles/
├── bootstrap.sh        # Re-run entry point: stow + non-stow symlinks
├── install.sh          # Fresh-machine installer (Linux/macOS, profiles: minimal/dev)
├── test.sh             # Smoke-tests install.sh on Docker (Linux) and Tart (macOS VM)
├── validate.sh         # Fast local validation (<10s, no Docker/sudo)
├── AGENTS.md           # This file (agent instructions; home/.claude/CLAUDE.md symlinks here)
├── ONBOARDING.md        # tmux/nvim/zsh keybinding tutorial for a new machine
├── bin/                # → ~/.local/bin/
├── config/             # → ~/.config/
├── home/               # → ~/
│   ├── .agents/        # Links to the rules and skills in ~/src/home
│   ├── .claude/        # Claude Code rules symlink, settings, hooks, skills and agents links
│   ├── .codex/         # Codex config (AGENTS.md symlink, rules seed, agents link)
│   └── .pi/            # Pi config (AGENTS.md symlink, settings)
├── applications/       # → ~/.local/share/applications/
├── marta/              # → ~/ (macOS only, Marta file manager config)
├── system-bin/         # → ~/.local/bin/ (Linux only)
├── etc/                # → /etc/
├── secrets/            # → ~/.local/secrets/ (only README.md tracked; rest gitignored)
├── share/              # Non-stow assets bootstrap copies or links (networkmanager, tlp, herdr sessionizer config)
├── docs/               # agent-skills.md (where rules and skills come from) — everything else moved to
│                       # knowledge/dotfiles/ in personal-agent; see its repo-map.md
└── .githooks/          # pre-commit runs ./validate.sh
```
