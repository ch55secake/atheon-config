## Agent builds

- In Git worktrees with a root `nova.toml`, use Nova for every build, check, lint, test and benchmark. This includes custom scripts, individual packages, targeted tests and commands outside the usual task runner.
- Prefix the full command with `nova` or `nova run --` from the usual working directory. Keep toolchain selectors, flags and arguments intact. Examples: `nova cargo +stable test`, `nova run -- npm run build`, `nova uv run pytest -q`, `nova run -- ./scripts/verify.sh`. Use `nova run -- sh -c 'npm ci && npm run build'` when steps need the same remote workspace.
- Aegis (macOS) and Rake (Linux) can take each other's queued work. Aegis is preferred by default; use `nova --prefer rake` to try Rake first. Pin OS-specific commands with `nova -b aegis` or `nova -b rake`. Builds with artifact retrieval stay on the selected builder.
- For Caelum, use `nova nix develop -c make check` for the pinned toolchain. Use `nova make app`, `nova make cli` or `nova make build` to retrieve the configured outputs.
- Keep edits, formatting that writes files, Git operations, interactive runs, watch mode and previews local. Read-only formatting checks go through Nova.
- If Nova fails, report the failure and check `nova doctor` for connection problems. Do not bypass routing or retry a build locally without explicit direction.
