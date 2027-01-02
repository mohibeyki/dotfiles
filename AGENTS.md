# Agent Guidance — Mohi's NixOS/Home Manager Dotfiles

## Project overview

This flake manages two systems:

- `sauron`: NixOS desktop (`x86_64-linux`) with Hyprland/UWSM (default), niri, Dux Shell, Plasma, NVIDIA, Flatpak, gaming, rootless Docker, and Home Manager.
- `legolas`: macOS (`aarch64-darwin`) with nix-darwin and Home Manager.

Home Manager is integrated into each system rebuild; do not use a separate interactive `home-manager switch` workflow.

## Rebuild and validation

```sh
# NixOS
sudo nixos-rebuild switch --flake .#sauron

# macOS
nix run nix-darwin -- switch --flake .#legolas

# Update flake inputs
nix flake update

# Evaluate the host derivation without building it
nix eval .#nixosConfigurations.sauron.config.system.build.toplevel.drvPath
nix eval .#darwinConfigurations.legolas.system.drvPath

# Current-system flake checks: host-eval and format
nix flake check

# Format and static analysis
nix fmt
statix check
```

`nix flake check --all-systems` needs a builder for the other platform. The flake's per-system `host-eval` check evaluates the matching host configuration; it does not build or deploy the host.

## Repository layout

- `flake.nix` — `flake-parts` outputs, host configurations, development shells, and host-evaluation and `format` checks.
- `flake.lock` — locked input revisions.
- `nixos-configurations/sauron/` — NixOS host definition and generated hardware configuration.
- `darwin-configurations/legolas/` — nix-darwin host definition.
- `nixos-modules/` — NixOS base, desktop, Hyprland, niri, greeter, Secure Boot, gaming, NVIDIA, and containers modules.
- `darwin-modules/` — Darwin settings and imports for shared system modules.
- `modules/` — shared Nix settings, fonts, packages, and system development tools.
- `packages/strata/` — the Strata engines (CUDA, `sm_89`; `q4_lite` for Qwen, `strata-glimmer` for Glimmer), the server, and the model setup script.
- `home-configurations/mohi/` — shared Home Manager username, home directory, and state version.
- `home-modules/` — shared Home Manager settings; `home-modules/nixos/` contains Linux desktop modules, Hyprland Lua files, and niri KDL files.
- `darwin-modules/homebrew.nix` — nix-homebrew pins Homebrew and its core and cask taps; nix-darwin installs the OmniWM cask, with OmniWM `settings.luau` and `init.luau` in `home-modules/omniwm/`.

## Flake architecture

`flake.nix` uses `flake-parts` to define `nixosConfigurations.sauron` and `darwinConfigurations.legolas`. It passes `inputs` and `overlays` to the host modules with `specialArgs`. The NixOS host composes Home Manager, nix-flatpak, shared modules, and the NixOS module aggregate. The Darwin host composes the Darwin module aggregate, which imports Home Manager and shared system modules.

Home Manager's `dotfiles.host` option carries NixOS-specific values:

- `isNvidia` selects NVIDIA environment variables.
- `monitors` defines monitor short name (`main`, `side`), output, mode, position, scale, bit depth, VRR, color mode, and optional ICC profile.
- `workspaces` defines Hyprland workspace IDs, monitor assignments, defaults, and persistence.

`home-modules/nixos/hyprland.nix` generates host Lua data and `uwsm/env-hyprland`. Hyprland runs through UWSM. niri is a second session that runs through `niri-session` and `niri.service`. `home-modules/nixos/session.nix` holds the session units that start Dux Shell, 1Password, and Seafile, and the environment variables that both sessions use. 1Password and Seafile are ordered after Dux Shell for tray integration. `hypr/hyprland.lua` loads only the Dux-generated `dms/windowrules.lua` and `dms/layout.lua` from `~/.config/hypr/dms/` with `pcall(require, ...)`, before the repo's settings so the repo wins on overlapping keys; the other Dux fragments are skipped on purpose. Keybinds are split into `binds.lua` and `binds-dux.lua`, which share helpers from `bind-util.lua`. Upstream Dux identifiers keep their `dms` names (the `dms` CLI, `dms.service`, `programs.dank-material-shell`, the `dms-greeter` user, `~/.config/hypr/dms/`); repo-owned names use `dux`. The main and side monitor hardware descriptions are intentionally specific to `sauron`; niri and the monitor menu use the monitor names `main` and `side`. Do not generalize these identifiers unless asked. NixOS desktop modules are not imported on Darwin.

`home-modules/nixos/niri.nix` installs the KDL files in `niri/`, adds the generated `host.kdl`, and runs `niri validate` at build time. niri includes only the Dux files `niri/dms/layout.kdl` and `niri/dms/windowrules.kdl`. niri needs the exact refresh rate in `monitors.mode`.

`monitor-menu` (Super+Shift+M, both sessions) selects both monitors, main only, or side only. The choice is in `~/.local/state/monitor-menu/choice`.

## Local model server

`home-modules/nixos/llm-serving/` runs two models with Strata on `sauron`: Qwen4-35B-A3B (fast) and Muse Glimmer 1.5 30B (careful).

- `models.nix` holds one entry for each model. The services, client configs, fish functions, and widget data come from it. Add a model there, and add its files to `packages/strata/setup-model.py`.
- `llm-serving-qwen.service` and `llm-serving-glimmer.service` are systemd user services. They do not start at login. `systemctl --user start llm-serving-qwen` returns when the server is healthy. Logs: `journalctl --user -u llm-serving-<model>` and `~/.local/state/strata/<model>-engine.log`.
- Only one model runs at a time, on `127.0.0.1:8095`. `Conflicts=` and `After=` make systemd stop one before it starts the other.
- `qwenVramReserveMib` in `models.nix` sets the VRAM that stays free with Qwen. Glimmer leaves about 3 GB free.
- Glimmer uses reasoning effort `low` when a request names none. A client can select `medium`, `high`, or `xhigh`. The server applies the sampling of the model card.
- Fish functions `opencode-qwen`, `opencode-glimmer`, `pi-qwen`, and `pi-glimmer` start the service and then the client. They ask before they stop the other model. They do not change the client settings in the home directory.
- The Dux plugin in `plugin/` shows the model state and GPU use. Its popout starts, stops, and switches models. Middle click starts or stops the last model. The defaults for the shown statistics and the poll interval are in `default.nix`. Changes in the popout are kept in the Dux plugin state.
- Nix enables the plugin, and `home-modules/nixos/dux.nix` puts it in the bar. `settings.json` and `plugin_settings.json` are read-only, so change the bar and the plugin switches in Nix.
- The release tag of the `strata` input in `flake.nix` pins Strata. Change the tag to update it.
- Model files are in `~/.local/share/strata`, not in the Nix store. Run `strata-setup [qwen|glimmer|all]` to download and prepare them. It keeps the files that are there. `strata-setup --from DIR` reuses the files of an older Strata folder.

## Configuration conventions

- Put shared Home Manager modules in `home-modules/` and import them from `home-modules/default.nix`.
- `home-modules/herdr.nix` configures Herdr; on macOS, `home-modules/herdr/` holds the live Herdr app `keys.json` and `settings.json`.
- `home-modules/AGENTS.md` is the shared global agent rules file, linked to Claude Code and Pi by `home-modules/agents.nix`.
- Put Linux desktop Home Manager modules in `home-modules/nixos/` and import them from `home-modules/nixos/default.nix`.
- Put NixOS system settings in the most relevant `nixos-modules/` module. Shared system settings belong in `modules/`; Darwin-specific settings belong in `darwin-modules/`.
- Keep `system.stateVersion` and `home.stateVersion` at their existing compatibility values when upgrading.
- `nixpkgs` must track `nixos-unstable`, not `nixpkgs-unstable`. Only the NixOS channel is published to `cache.nixos.org`. Do not change that branch to chase newer packages.
- `nixos-configurations/sauron/hardware.nix` is generated by `nixos-generate-config`; edits can be overwritten by regeneration. Preserve its disk UUIDs and mount semantics when changing its formatting or structure.
- `sauron` currently uses the latest NVIDIA driver package with open kernel modules, not the beta package.
- The NixOS firewall is intentionally disabled for `sauron` as a deliberate home-machine preference. Do not recommend enabling it based only on generic NAT/IPv6 concerns; revisit only if the user asks or a concrete exposure is identified.
- System-level development tools live in `modules/system-dev.nix`; user-level tools live in `home-modules/user-dev.nix`. Language servers and formatters belong in per-project development shells, not the system profile. This flake exposes `nix`, `lua`, `python`, `web`, and `writing` shells for that purpose.
- Coding-agent CLI packages from the `llm-agents` input, including Pi and OpenCode, are selected in `home-modules/user-dev.nix`. Pi is intentionally Nix-managed through `llm-agents`, not npm-managed. OpenCode should have no custom Home Manager config unless requested.
- SSH client aliases are in `home-modules/ssh.nix`. `home-modules/onepassword.nix` configures the 1Password SSH agent socket, and `home-modules/git.nix` configures SSH commit signing through the 1Password signing helper. The active Sauron signing identity is stored in 1Password. If a signed commit fails with an agent or socket error, wait for the user to unlock 1Password; do not start or restart the 1Password service.
- Grok is signed in with `grok login`, not an API key. Do not add LLM API keys to Nix, 1Password, or `~/.config/llm.conf` unless the user asks.
- Secure Boot is enabled with Lanzaboote. Do not delete or rotate the keys in `/var/lib/sbctl`.
- No auto-commit or push. The user handles Git commits and pushes unless they explicitly ask for one.

## Current flake inputs

| Input | Purpose |
| --- | --- |
| `nixpkgs` | NixOS unstable channel, published to cache.nixos.org |
| `flake-parts` | Flake output organization |
| `home-manager` | Home Manager on NixOS and Darwin |
| `nix-darwin` | macOS system configuration |
| `hyprland` | Hyprland packages and NixOS module |
| `nix-flatpak` | Flatpak integration on NixOS |
| `dux` | Dux Shell Home Manager module |
| `dgop` | Dux system monitoring CLI |
| `dux-plugin-registry` | Dux Shell plugins |
| `rose-pine-hyprcursor` | Hyprcursor theme |
| `neovim-nightly-overlay` | Nightly Neovim overlay |
| `llm-agents` | LLM command-line tools |
| `lanzaboote` | Secure Boot |
| `strata` | Strata source for the local model server |
| `nix-homebrew` | Pinned Homebrew on macOS |
| `homebrew-core` | Pinned Homebrew core tap |
| `homebrew-cask` | Pinned Homebrew cask tap |

## Adding packages

- NixOS system packages: the relevant `nixos-modules/` module, or `modules/system-dev.nix` for system-level development tools.
- Darwin system packages: `darwin-modules/default.nix` or the shared system module when appropriate.
- User packages: the appropriate Home Manager module under `home-modules/`.

After changes, run the relevant host evaluation, `nix fmt`, and `statix check`. Apply system and Home Manager changes using the host rebuild command above.
