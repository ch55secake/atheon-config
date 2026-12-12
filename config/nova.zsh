# Only agent command shells. Ordinary terminals and scripts keep their own tools.
if [[ ! -o interactive && -n ${ZSH_EXECUTION_STRING-} &&
      ( -n ${OPENCODE_SESSION_ID-} || -n ${CODEX_THREAD_ID-} ) ]]; then
  function make cargo go nix {
    local task="$0:${1-}" root
    if [[ $task == nix:develop && ( ${2-} == -c || ${2-} == --command ) ]]; then
      task="${3-}:${4-}"
    fi

    case $task in
      make:app|make:build|make:check|make:cli|make:lint|make:test|\
      cargo:build|cargo:check|cargo:clippy|cargo:test|go:build|go:test)
        if root=$(command git rev-parse --show-toplevel 2>/dev/null) && [[ -f "$root/nova.toml" ]]; then
          command nova run -- "$0" "$@"
          return $?
        fi
        ;;
    esac
    command "$0" "$@"
  }
fi
