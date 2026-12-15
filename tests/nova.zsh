# Exercise the generated shell and real PATH wrappers without SSH or a builder.
set -eu
cd "$NIX_BUILD_TOP"
export HOME=$PWD
nova_cli=$1
# Prevent nix-darwin's /etc/zshenv from replacing the test PATH.
export __NIX_DARWIN_SET_ENVIRONMENT_DONE=1 ZDOTDIR=$PWD
unset OPENCODE_SESSION_ID CODEX_THREAD_ID
git init -q repo
mkdir bin "repo/sub dir"
cat > bin/probe <<'EOF'
#!/bin/zsh -f
print -rl -- "$PWD" "${0:t}" "$@"
if [[ ${0:t} == nova ]]; then exit 42; fi
EOF
chmod +x bin/probe
for tool in nova make cargo rustc rustup go nix npm uv; do ln -s probe "bin/$tool"; done
path=("$PWD/bin" "${path[@]}")

expect() {
  local route=$1 code=0 expected=0 output
  shift
  local -a args=("$@")
  if [[ $route == compact ]]; then
    args=(nova run --compact -- "$@")
    expected=42
  elif [[ $route == remote ]]; then
    args=(nova run -- "$@")
    expected=42
  elif [[ $route == artifact:* ]]; then
    args=(nova run --artifact "${route#artifact:}" -- "$@")
    expected=42
  fi
  # env bypasses shell functions. A failed remote command must not run twice.
  output=$(zsh -c 'env "$@"' -- "$@") || code=$?
  if [[ $code != $expected || $output != "$(print -rl -- "$PWD" "${args[@]}")" ]]; then
    print -u2 -- "Expected $route: $*; got exit $code and: $output"
    exit 1
  fi
}

cd "repo/sub dir"
export OPENCODE_SESSION_ID=test
expect local go test ./...
git -c user.name=Test -c user.email=test@example.org commit --allow-empty -qm base
git worktree add --detach -q ../../linked HEAD
"$nova_cli" routing enable
cd ../../linked
expect remote go test ./...
"$nova_cli" routing disable --worktree
expect local go test ./...
cd "../repo/sub dir"
expect remote go test ./...
"$nova_cli" routing disable
expect local go test ./...
touch ../nova.toml
expect remote make -j4 test-race
expect remote go -C src vet ./...
expect compact cargo +stable test -- 'two words' '' '$USER'
expect compact nix develop .#ci -c make check
expect compact make -j4 build
expect compact cargo nextest run
expect remote cargo test --message-format=json
expect remote cargo check --message-format json
expect remote cargo test -- --list
expect remote cargo test -- --nocapture
expect remote cargo fmt --all -- --check
expect 'artifact:sub dir/main' rustc src/main.rs
expect 'artifact:sub dir/my app' rustc +stable -o 'my app' main.rs
expect 'artifact:sub dir/main' nix develop -c rustc --edition=2024 main.rs
expect remote rustup run stable rustc --emit=metadata lib.rs
expect local rustc -vV
expect local rustc --print sysroot
expect local rustc -o /tmp/demo main.rs
expect local rustc -
CARGO_CRATE_NAME=demo expect local rustc --crate-name demo src/lib.rs
expect local make dev
expect local make cli-run
expect local cargo run --bin demo
cd ..
expect artifact:demo rustc demo.rs
cd "sub dir"
expect remote nix develop -c cargo test -- --format json
expect remote go test -json ./...
expect remote nix flake check
expect local nix flake check --no-build
expect local cargo fmt
expect local make previews
unset OPENCODE_SESSION_ID
expect local make check
export CODEX_THREAD_ID=test
expect compact nix develop -c cargo clippy --all-targets -- -D warnings
expect remote cargo build -vv
expect remote npm --prefix web run test:unit
expect remote uv run python -m pytest
expect local npm ci
expect local npm run test -- --watch
expect local uv run ruff check --fix
