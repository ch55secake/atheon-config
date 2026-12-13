#!/bin/zsh -f
# Each name in the agent-only bin directory links here. Remove it before
# running either Nova or a local tool so neither can invoke itself.
tool=${0:t}
path=("${(@)path:#${0:h}}")
typeset -a output_flags
typeset rust_output

# Cargo owns its compiler subprocesses and must see all intermediate files.
# For standalone binaries, retrieve the output relative to the caller's cwd.
rust_compile() {
  [[ -z ${CARGO_CRATE_NAME-} && -z ${CARGO_PKG_NAME-} ]] || return 1
  local source='' output='' simple=1
  while (( $# )); do
    case $1 in
      -V*|-vV|--version|--print|--print=*|--explain|--explain=*|-|/*) return 1 ;;
      -o)
        (( $# > 1 )) || return 1
        shift
        output=$1 ;;
      -o?*) output=${1#-o} ;;
      +*|--edition=*|--test|-O|-g) ;;
      *.rs) source=$1 ;;
      *) simple=0 ;;
    esac
    shift
  done
  [[ -n $source ]] || return 1
  if [[ -n $output ]]; then
    [[ $output != /* && /$output/ != */../* ]] || return 1
    [[ $output == - ]] || rust_output=$output
  elif (( simple )); then
    rust_output=${source:t:r}
  fi
}

# Match whole words in project task names: ui-build, test:unit, check_all.
build_task() {
  local name="-${1//[.:_]/-}-"
  [[ $name != *-(dev|run|watch|serve|preview|install|deploy|publish|fix|write|update)-* &&
     $name == *-(build|compile|check|test|tests|lint|vet|verify|validate|typecheck|bench|coverage|ci)-* ]]
}

# Inspect a copy of the arguments, never shell text. The original outer
# command (including its toolchain, flags and arguments) is sent intact.
build_command() {
  (( $# )) || return 1
  local cmd=$1 arg
  shift

  # Editing modes, queries and watch processes belong on this machine.
  for arg; do
    case $cmd:$arg in
      (go|cargo):--) break ;; # The remaining arguments are for the test binary.
      *:(-h|--help|--version|--dry-run|--fix|--fix=*|--write|--watch|--watchAll|--open)) return 1 ;;
      (make|gmake|just|task|ninja):(-n|--list|--summary|--show|-V)) return 1 ;;
      (make|gmake):(-v|-p|-q|--question|--print-data-base)) return 1 ;;
      (just|task):(-l|--list-all|--dump|--edit)) return 1 ;;
      ninja:-t|ctest:-N|tsc:-w|vitest:watch|nix:--no-build) return 1 ;;
      (npm|pnpm|yarn|bun|tsc|eslint):-v|(cargo|pytest|ruff):-V) return 1 ;;
    esac
  done

  case $cmd in
    rustc) rust_compile "$@"; return ;;
    cmake)
      [[ $1 == --build ]]
      return ;;
    python|python3)
      while [[ $1 == -[BIOSu]* ]]; do shift; done
      [[ $1 != /* && ${1:t} == (test_*.py|*_test.py) ]] && return 0
      [[ $1 == -m ]] || return 1
      case $2 in
        pytest|unittest|mypy|build) return 0 ;;
        ruff) build_command "${@:2}"; return ;;
        *) return 1 ;;
      esac ;;
    pytest|mypy|staticcheck|ctest|tsc|eslint|jest|vitest) return 0 ;;
  esac

  # Skip toolchain selectors and global options before the action.
  local default_goal=1
  while (( $# )); do
    case $1 in
      --) shift; break ;;
      clean)
        # "make clean build" is a build; "make clean" is local.
        [[ $cmd == (make|gmake) ]] || break
        default_goal=0
        shift ;;
      -j|--jobs)
        shift
        [[ $1 == <-> ]] && shift ;;
      -w)
        shift
        [[ $cmd == (npm|yarn|just) && $# -gt 0 ]] && shift ;;
      -C|--directory|-f|--file|--justfile|--config|--color|--manifest-path|\
      --workspace|--prefix|-F|--filter|--cwd|--project|--package-path|\
      --with|--python|--group|--package)
        (( $# >= 2 )) || return 1
        shift 2 ;;
      -*|+*|[[:alpha:]_]*=*) shift ;;
      *) break ;;
    esac
  done

  case $cmd in
    make|gmake|ninja|just|task)
      # Inspect goals after options such as "-C dev" have been consumed.
      for arg; do
        [[ $arg == (install|uninstall|deploy|publish|fmt|format|dev|previews) ]] && return 1
      done
      if [[ $cmd == (make|gmake) && $1 == (app|build|check|cli|lint|test) ]]; then
        output_flags=(--compact)
      fi
      [[ $cmd == ninja ]] && return 0
      [[ ( $# == 0 && $default_goal == 1 ) || $1 == (all|app|cli|docs|workers|specs|structure) ]] ||
        build_task "$1" ;;
    nix)
      case $1 in
        build) return 0 ;;
        flake) [[ $2 == check ]] ;;
        develop|shell)
          while (( $# )) && [[ $1 != (-c|--command) ]]; do shift; done
          build_command "${@:2}" ;;
        *) return 1 ;;
      esac ;;
    go)
      [[ $1 == (build|test|vet) || ( $1 == tool && $2 == (vet|staticcheck|golangci-lint) ) ||
         ( $1 == run && $2 == */golangci-lint(@*|) && $3 == run ) ]] ;;
    cargo)
      if [[ $1 == (b|build|c|check|t|test|clippy) || ( $1 == nextest && $2 == run ) ]]; then
        output_flags=(--compact)
      fi
      [[ $1 == (b|build|c|check|t|test|bench|clippy|doc|rustc|rustdoc|audit|deny|llvm-cov|tarpaulin) ||
         ( $1 == nextest && $2 == run ) || ( $1 == fmt && ${@[(Ie)--check]} -gt 0 ) ]] ;;
    rustup) [[ $1 == run ]] && build_command "${@:3}" ;;
    swift|spock) [[ $1 == (build|test) ]] ;;
    xcodebuild)
      for arg; do
        [[ $arg == (build|test|analyze|build-for-testing|test-without-building) ]] && return 0
      done
      return 1 ;;
    next|vite) [[ $1 == build ]] ;;
    npm|pnpm|yarn|bun)
      case $1 in
        ci) return 1 ;; # npm ci installs dependencies.
        exec|x) build_command env "${@:2}" ;;
        workspace) build_command "$cmd" "${@:3}" ;;
        run|run-script) build_command script "${@:2}" ;;
        tsc|eslint|jest|vitest|next|vite) build_command "$@" ;;
        *) build_task "$1" ;;
      esac ;;
    script) build_task "$1" ;;
    env|npx|bunx) build_command "$@" ;;
    uv|poetry)
      if [[ $1 == run ]]; then
        build_command env "${@:2}"
      else
        [[ $1 == build ]]
      fi ;;
    ruff) [[ $1 == check || ( $1 == format && ${@[(Ie)--check]} -gt 0 ) ]] ;;
    golangci-lint) [[ $1 == run ]] ;;
    *) return 1 ;;
  esac
}

# A child script may have changed directory since the agent shell started.
if [[ -n ${OPENCODE_SESSION_ID-} || -n ${CODEX_THREAD_ID-} ]] &&
   build_command "$tool" "$@" &&
   root=$(git rev-parse --show-toplevel 2>/dev/null) && [[ -f $root/nova.toml ]]; then
  # Keep structured data, test discovery and explicitly verbose output intact.
  # Inspect the whole invocation, including arguments after Cargo's --.
  for arg; do
    case $arg in
      -json|--json*|--message-format*|--format*|--output-format*|--reporter*|\
      --list|--nocapture|--no-capture|--show-output|--verbose|-v|-vv|-vvv)
        output_flags=()
        break ;;
    esac
  done
  if [[ -n $rust_output ]]; then
    prefix=$(git rev-parse --show-prefix) || exit 1
    output_flags+=(--artifact "$prefix$rust_output")
  fi
  exec nova run "${output_flags[@]}" -- "$tool" "$@"
else
  exec "$tool" "$@"
fi
