## Agent builds

- In Git worktrees with a root `nova.toml`, run builds, checks, lint and tests through Nova from the usual working directory. For example, use `nova make build`, `nova make check` or `nova cargo test`. Preserve the project's arguments.
- Aegis is the default. When it is full, commands without artifact retrieval can run on Rake (Linux). Pin macOS-specific commands with `nova -b aegis`.
- For Caelum, use `nova nix develop -c make check` for the pinned toolchain. Use `nova make app`, `nova make cli` or `nova make build` to retrieve the configured outputs.
- Keep editing, formatting, Git operations, interactive runs and previews local. If Nova fails, report the failure and check `nova doctor` for connection problems. Do not retry a build locally without explicit direction.
