# atheon-config

Declarative macOS configuration powered by Nix.

This repository is the source of truth for my Mac: system settings, packages, applications, shell configuration, dotfiles, and development tooling are defined here rather than configured manually.

## Stack

* **Determinate Nix** — Nix installation and daemon
* **nix-darwin** — macOS system configuration
* **Home Manager** — user environment and dotfiles
* **Homebrew** — native macOS applications and Brew-only packages
* **Just** — interface for common configuration tasks

## Repository structure

```text
atheon-config/
├── flake.nix
├── flake.lock
├── configuration.nix
├── home.nix
├── justfile
└── config/
    ├── aerospace/
    │   └── aerospace.toml
    └── ghostty/
        └── config
```

### `flake.nix`

Defines and pins the core dependencies:

* nixpkgs
* nix-darwin
* Home Manager

The machine is exposed as the `atheon` Darwin configuration.

### `configuration.nix`

Machine-level macOS configuration.

This includes:

* system packages
* Homebrew
* native macOS applications
* macOS defaults
* keyboard configuration
* Dock configuration
* system-level Zsh support

Determinate owns the Nix installation itself, so nix-darwin is configured with:

```nix
nix.enable = false;
```

### `home.nix`

User-level configuration managed by Home Manager.

This includes:

* Git
* Zsh
* aliases
* CLI packages
* dotfiles
* `.hushlogin`
* application configuration links

Application configuration such as Ghostty and AeroSpace lives in this repository and is deployed into `~/.config` by Home Manager.

## Package ownership

As a general rule:

```text
Nix / Home Manager
├── CLI tools
├── Git
├── shell tooling
├── development tooling
└── dotfiles

Homebrew
├── native macOS applications
├── GUI applications
├── Homebrew casks
└── software where Brew is preferable to nixpkgs
```

Avoid installing software manually when it can reasonably be declared here.

If an application should permanently exist on the machine, add it to the configuration and rebuild.

If it should no longer exist, remove it from the configuration and rebuild.

## Applications

Native applications are managed declaratively through nix-darwin's Homebrew integration.

Current examples include:

* Ghostty
* Rex (`rex-app`)
* AeroSpace
* PyCharm
* GoLand

AeroSpace uses its official Homebrew tap.

OpenCode is installed through its Homebrew tap.

Use fully qualified names for third-party casks and formulae. That lets
nix-darwin grant trust per package and retain it through Brew Bundle cleanup.

To register an existing Rex installation, run
`brew install --cask --adopt rex-app` in a terminal with App Management access.

Homebrew installs the Caelum desktop app and CLI during `just rebuild`.
With an MCP-capable CLI (0.1.310 or newer), register the running desktop's
session tools once with `opencode mcp add caelum --global -- /opt/homebrew/bin/caelum mcp`.

Homebrew installs Tachyon during `just rebuild`. Home Manager links
`config/tachyon/config.toml` to `~/.config/tachyon/config.toml`.

For automatic release secrets, add two generic passwords in Keychain Access
with service `tachyon` and accounts `RELEASE_PLEASE_TOKEN` and `HOMEBREW_TAP_TOKEN`.
Use `tachyon new example --no-secrets` to skip provisioning.

## Agent builds

Homebrew installs [Nova](https://github.com/ch55secake/nova) during `just rebuild`.
Use `brew upgrade ch55secake/tap/nova` between rebuilds. Home Manager registers
`aegis` (the default) and `rake` as each other's fallback on first use. An
existing Nova registry takes precedence. `nova doctor -b rake` checks Rake
and `nova history` shows where commands ran. Both SSH aliases reuse connections
for 15 seconds after the last command.

Home Manager enables Resonance export for future Nova builds in all Git
repositories on each activation. The project alias defaults to the primary
checkout name in lowercase. Store the Nova service token in Keychain under
`ingest.caelurium.dev`, account `nova`. Check with `nova history export status
--global`. Run `nova history export disable` inside a repository to exclude
it and its worktrees across rebuilds.

Home Manager writes Caelum's project aliases to `~/.caelum/resonance.json`.
New measured desktop turns in the listed checkouts and linked worktrees
use the `caelum` Keychain account for `ingest.caelurium.dev`. Edit the list
in `home.nix`, rebuild and restart Caelum to change the selection.
Only the `resonance` alias opts into v3 token splits and bounded live
request/tool timings. To stop the pilot, remove `execution_project` from
`home.nix`, rebuild and restart Caelum.

If the preferred builder is full, Nova immediately requests a slot on the
other one too. The first available builder runs the command. For example,
`nova --prefer rake go test ./...` tries Rake first, then Aegis. Pin a job
with `nova -b aegis` or `nova -b rake` for OS-specific commands. Builds
that retrieve artifacts stay on the selected builder.

To enable both directions on an existing installation, register Rake with
`nova builders add rake` if needed, then run:

```sh
nova builders set aegis --fallback rake
nova builders set rake --fallback aegis
```

Nova runs overlapping builds in separate workspaces, even from the same
checkout. New registrations size concurrency from the builder's CPU and
memory. Run `nova builders deploy aegis` to see the current limit, or
`nova builders set aegis --max-jobs auto` to replace an older fixed limit.

Home Manager owns `~/Library/Application Support/nova/policy.toml` separately
from the mutable registry. It excludes GT3RS. Connect Tailscale before working
away from home. Nova tries the LAN first, then `aegis-ts` for Aegis and
`rake-via-aegis` for Rake. The latter uses Aegis as an SSH jump host, so
both travel routes require Aegis online. The same host keys are checked on
both paths. `nova builders show NAME` lists alternate routes.

Aegis targets 100 GiB for Nova workspaces and requires 25 GiB free before
admitting builds. Check `nova storage -b aegis` or preview oldest-first
cleanup with `nova gc -b aegis`. Add `--apply` to enforce the limits now.

### Warm Boat builder

Install the [Boat CLI](https://docs.boat.dev/quickstart) separately if you
use this provider. Nova and the shell integration expect `~/.ascii/bin/boat`.
Sign in with that executable before requesting a Linux sandbox.

```sh
nova run --provision boat -- go test ./...
nova run --provision boat -- cargo test --locked
nova providers status boat
nova providers stop boat
```

The first invocation starts one VM. Subsequent builds on this Mac reuse its
toolchains, workspaces and caches, including across concurrent Nova sessions.
The last build to finish resets Boat's lifetime to **two hours**. Idle time
counts against the plan. `nova providers stop boat` deletes the VM immediately unless
a Nova job is using it.

When Aegis and Rake are saturated, eligible runs can use the shared Linux
Boat VM. Nova tries warm capacity first, then starts a VM after two jobs
wait 15 seconds or one waits 45 seconds. Short workloads can defer a cold
start. The local limit is five automatic attempts per UTC day. Pins, artifact
retrieval and macOS requirements bypass overflow. For private projects set
`enabled = false` under `[autoscaling]` in `nova.toml` to prevent automatic
source uploads to Boat. Use `nova stats --autoscaling --since 24h` to inspect
usage or set `observe_only = true` in the Home Manager policy to measure only.

Only use this shared builder for mutually trusted projects. Nova sends the
usual source inventory and Git history to the sandbox.
Nova's Boat adapter uses the default machine with stored
environment credentials, monitoring and snapshots disabled. It needs outbound
IPv4 access to `api.ipify.org` to restrict inbound connections to this client's
address. It uses a per-VM SSH key and pins the host key through Boat's API.
After expiry, the next request removes stale keys and starts a new VM.
Nova renews the lease during long builds. Boat enforces the lifetime even
if the laptop disconnects.

### Agent routing

Home Manager checks for `inforest setup` before removing old integration
links. If the check fails, update `ch55secake/tap/inforest` to 0.1.15 or
newer and repeat the switch. After setup, review the Codex hooks with
`/hooks`.

Home Manager enables automatic local worktree refills when the installed
CLI supports them. Run `inforest prewarm --auto status` to check.

Run `nova routing enable` to opt in a repository and all its linked worktrees.
`nova routing status` explains the effective setting. A root `nova.toml` also
opts in its own checkout. `nova routing disable --worktree` overrides both.
Only the current checkout supplies sync exclusions and artifact mappings.
OpenCode and Codex get
the same [instructions](config/nova.md) to send builds, checks, lint, tests
and benchmarks through Nova, including project-specific scripts.

The Homebrew formula ships [Nova's agent integration](https://github.com/ch55secake/nova/blob/main/docs/configuration.md#agent-integration)
and Boat adapter. Home Manager sources the Zsh hook via Homebrew's `opt` path. No manual
installation or editing of `.zshenv` is needed.

For Caelum, Zsh sets `CAELUM_DEV_BUILDER=nova` so `make dev`
and `make cli-run` build remotely and launch locally even in interactive shells.
Use `CAELUM_DEV_BUILDER=local make dev` for a local build.

## macOS configuration

macOS preferences are managed through nix-darwin where possible.

Current configuration includes:

* Caps Lock → Control
* automatically hidden Dock
* Dock recent applications disabled
* automatic Space reordering disabled

The goal is to avoid manually configuring System Settings when the preference can be expressed declaratively.

## Dotfiles

Home Manager owns user configuration files.

For example:

```text
config/ghostty/config
        ↓
~/.config/ghostty/config
```

and:

```text
config/aerospace/aerospace.toml
        ↓
~/.config/aerospace/aerospace.toml
```

This means application configuration is versioned alongside the rest of the machine.

## Commands

The `justfile` provides the primary interface for managing the machine.

Show available commands:

```bash
just
```

Validate the configuration:

```bash
just check
```

Apply the current configuration:

```bash
just apply
```

Update flake inputs:

```bash
just update
```

Update dependencies and apply the resulting configuration:

```bash
just upgrade
```

Inspect configuration changes:

```bash
just diff
```

## Normal workflow

Make changes to the repository:

```bash
$EDITOR home.nix
```

or:

```bash
$EDITOR configuration.nix
```

Then:

```bash
just check
just apply
```

Verify the changes and commit them:

```bash
git diff
git add .
git commit
git push
```

`flake.lock` is committed so the machine uses known versions of nixpkgs, nix-darwin, and Home Manager.

The lock file pins the Nix inputs. Rebuilds also update Homebrew packages
and remove undeclared Homebrew installs.

## Fresh Mac bootstrap

The eventual goal is for provisioning a new Mac to be approximately:

### 1. Install Apple's Command Line Tools

```bash
xcode-select --install
```

### 2. Install Determinate Nix and Homebrew

Install Determinate Nix using its official macOS installer.
Install [Homebrew](https://brew.sh/) at `/opt/homebrew` before the first
switch. The nix-darwin module requires the `brew` executable.

### 3. Configure GitHub access

Set up the minimum Git/SSH configuration required to clone this repository.

Do not store private SSH keys in this repository.

### 4. Clone the configuration

```bash
mkdir -p ~/Projects
cd ~/Projects
git clone <repository> atheon-config
cd atheon-config
```

### 5. Bootstrap nix-darwin

Before `just` and the normal shell environment exist:

```bash
sudo nix run github:nix-darwin/nix-darwin#darwin-rebuild -- switch --flake .
```

This activates nix-darwin and Home Manager.

### 6. Apply normally

After bootstrap:

```bash
just apply
```

From this point onward, configuration changes should happen through this repository rather than manual machine configuration.

## Philosophy

The repository describes the **desired state** of the machine.

Instead of:

> Install this package, change this setting, copy this dotfile.

the configuration says:

> This package exists, this setting has this value, and this dotfile has this content.

Nix, nix-darwin, Home Manager, and Homebrew are responsible for moving the machine toward that state.

The objective is that replacing the laptop should require as little knowledge of its previous manual configuration as possible.

Clone the repo, apply the configuration, and get the same environment back.

## Secrets

Secrets do **not** belong directly in the Nix configuration.

Do not commit:

* SSH private keys
* API tokens
* passwords
* credentials

Secret management should be handled separately with an appropriate encrypted secrets solution.

