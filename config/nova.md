## Agent builds

- In Git worktrees where `nova routing status --quiet` succeeds, use Nova for every build, check, lint, test and benchmark. This includes linked worktrees without `nova.toml`, custom scripts, individual packages and targeted tests.
- Prefix the full command with `nova` or `nova run --` from the usual working directory. Keep toolchain selectors, flags and arguments intact. Examples: `nova cargo +stable test`, `nova run -- npm run build`, `nova uv run pytest -q`, `nova run -- ./scripts/verify.sh`. Use `nova run -- sh -c 'npm ci && npm run build'` when steps need the same remote workspace.
- Let Nova choose the first available compatible builder. Do not add `-b`, `--builder` or `--prefer` unless the user explicitly requests a particular builder or OS. This includes `nix develop`, Cargo, tests and artifact builds. Don't guess a builder from the laptop's OS or a previous run. Use `nova history` to see where a command ran.
- Use `nova --compact` for noisy human-readable builds, lint and test runs. Replay full stdout and stderr with `nova history logs ID` before considering a rerun. Omit `--compact` for structured output, pipes, redirected files, benchmarks, test discovery and detailed diagnostics.
- For Caelum, use `nova --compact nix develop -c make check` for the pinned toolchain. Use `nova --compact make app`, `nova --compact make cli` or `nova --compact make build` to retrieve the configured outputs.
- Keep edits, formatting that writes files, Git operations, interactive runs, watch mode and previews local. Read-only formatting checks go through Nova.
- If Nova fails, report the failure and check `nova doctor` for connection problems. Do not bypass routing or retry a build locally without explicit direction.
