{ osConfig, pkgs, lib, ... }:

let
  brew = osConfig.homebrew.prefix;
  inforest = "${brew}/bin/inforest";
  nova = "${brew}/opt/nova";
  novaBoat = pkgs.writeShellScript "nova-boat" ''
    export BOAT_BIN="$HOME/.ascii/bin/boat"
    exec ${pkgs.python3}/bin/python3 ${nova}/libexec/boat.py "$@"
  '';
  spock = pkgs.callPackage ./pkgs/spock.nix { };
in
{
  home.username = "oscar";
  home.homeDirectory = "/Users/oscar";
  home.stateVersion = "26.05";

  home.sessionPath = [
    "$HOME/.ascii/bin"
  ];

  home.packages = with pkgs; [
    just
    go
    gopls
    python3
    uv
    spock
  ];

  # Bootstrap only: `nova builders` owns the mutable registry after first use.
  home.activation.nova = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    registry="$HOME/Library/Application Support/nova/config.toml"
    if [ ! -e "$registry" ]; then
      run mkdir -p "$(dirname "$registry")"
      run install -m 600 ${pkgs.writeText "nova-builders.toml" ''
        default_builder = "aegis"
        [builders.aegis]
        host = "aegis"
        fallback = "rake"
        [builders.rake]
        host = "rake"
        fallback = "aegis"
      ''} "$registry"
    fi
    # Homebrew may not have installed Nova yet on the first activation.
    if [ -x ${nova}/bin/nova ]; then
      run ${nova}/bin/nova history export enable --global
    else
      echo "Nova missing; rerun activation after Homebrew installs it to enable Resonance export." >&2
    fi
  '';

  # Keep the previous generation's hooks, plugin and skill until setup is available.
  home.activation.checkInforest = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
    if ! "${inforest}" setup --opencode --codex --help >/dev/null 2>&1; then
      echo "OpenCode and Codex setup requires ch55secake/tap/inforest 0.1.15 or newer." >&2
      exit 1
    fi
  '';

  home.activation.inforest = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run "${inforest}" setup --opencode --codex
    if "${inforest}" prewarm --auto status >/dev/null 2>&1; then
      run "${inforest}" prewarm --auto on
    fi
  '';

  home.file = {
    # Only registered aliases leave the machine. Linked worktrees inherit
    # the primary checkout's alias; credentials stay in Keychain.
    ".caelum/resonance.json".text = builtins.toJSON (
      builtins.listToAttrs (map (name: {
        name = "/Users/oscar/Projects/${name}";
        value = name;
      }) [
        "apollo"
        "augur"
        "boat-cli-rs"
        "boat-sdk-rs"
        "caelum"
        "concerta"
        "conflux"
        "dizzy"
        "evanescent"
        "glance"
        "helios"
        "izanami"
        "lx"
        "nova"
        "orbit"
        "resonance"
        "rust-structure"
        "stardust"
        "symphony"
        "tachyon"
        "vela"
        "weather-cli"
      ])
      // { execution_project = "resonance"; }
    );

    "Library/Application Support/nova/policy.toml".text = ''
      excluded_hosts = ["gt3rs"]

      [storage.aegis]
      max_workspace_gib = 100
      min_free_gib = 25

      [routes]
      aegis = ["aegis-ts"]
      rake = ["rake-via-aegis"]

      [autoscaling]
      enabled = true
      observe_only = false
      provider = "boat"
      platform = "linux/amd64"
      min_queued = 2
      pressure_duration = "15s"
      max_wait = "45s"
      max_instances = 1
      max_starts_per_day = 5

      [providers.boat]
      idle_timeout = "2h"
      create = ["${novaBoat}", "create"]
      check = ["${novaBoat}", "check"]
      renew = ["${novaBoat}", "renew"]
      destroy = ["${novaBoat}", "destroy"]
    '';
    # Silence the macOS login message
    ".hushlogin".text = "";

    ".codex/AGENTS.md".source = ./config/nova.md;

    # SSH keys trusted for Git signature verification
    ".config/git/allowed_signers".text = ''
      oscardjbackup@gmail.com ${builtins.readFile ./keys/oscar.pub}
    '';
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [ "~/.ssh/nova-boat/*/config" ];

    settings = {
      "*" = {
        AddKeysToAgent = "yes";
      };

      "github.com" = {
        HostName = "github.com";
        AddKeysToAgent = "yes";
        UseKeychain = "yes";
        IdentityFile = "/Users/oscar/.ssh/id_ed25519";
      };

      "mac-mini" = {
        HostName = "192.168.1.113";
        User = "oscar";
        IdentityFile = "/Users/oscar/.ssh/mac-mini";
        IdentitiesOnly = true;

        SetEnv = {
          TERM = "xterm-256color";
        };
      };

      "mac-mini-ts" = {
        HostName = "oscars-mac-mini.tail480d66.ts.net";
        User = "oscar";
        IdentityFile = "/Users/oscar/.ssh/mac-mini";
        IdentitiesOnly = true;

        SetEnv = {
          TERM = "xterm-256color";
        };
      };

      "aegis" = {
        HostName = "aegis.local";
        User = "oscar";
        IdentityFile = "/Users/oscar/.ssh/mac-mini";
        IdentitiesOnly = true;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/ctl-%C";
        ControlPersist = "15s";

        SetEnv = {
          TERM = "xterm-256color";
        };
      };

      "rake" = {
        HostName = "192.168.1.110";
        User = "ansible";
        IdentityFile = "/Users/oscar/.ssh/rake-ansible";
        IdentitiesOnly = true;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/ctl-%C";
        ControlPersist = "15s";
      };

      "aegis-ts" = {
        HostName = "aegis.tail480d66.ts.net";
        HostKeyAlias = "aegis.local";
        User = "oscar";
        IdentityFile = "/Users/oscar/.ssh/mac-mini";
        IdentitiesOnly = true;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/ctl-%C";
        ControlPersist = "15s";

        SetEnv = {
          TERM = "xterm-256color";
        };
      };

      "rake-via-aegis" = {
        HostName = "192.168.1.110";
        ProxyJump = "aegis-ts";
        User = "ansible";
        IdentityFile = "/Users/oscar/.ssh/rake-ansible";
        IdentitiesOnly = true;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/jump-%C";
        ControlPersist = "15s";
      };
    };
  };

  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "ch55secake";
        email = "oscardjbackup@gmail.com";
      };

      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;

      gpg.ssh.allowedSignersFile = "/Users/oscar/.config/git/allowed_signers";
    };

    signing = {
      key = "/Users/oscar/.ssh/id_ed25519.pub";
      format = "ssh";
      signByDefault = true;
    };
  };

  programs.zsh = {
    enable = true;
    envExtra = ''
      # Keep Brew completions and manpages, but give Nix tools priority in every shell.
      if [[ -o interactive ]]; then
        eval "$(${brew}/bin/brew shellenv zsh)"
      fi
      path=("''${(@)path:#${brew}/(bin|sbin)}" ${brew}/bin ${brew}/sbin)

      export CAELUM_DEV_BUILDER="''${CAELUM_DEV_BUILDER:-nova}"
      if [[ -r ${nova}/libexec/agents/init.zsh ]]; then
        source ${nova}/libexec/agents/init.zsh
      fi
    '';

    shellAliases = {
      rebuild = "just --justfile ~/Projects/atheon-config/justfile rebuild";

      # Navigation
      ".." = "cd ..";
      "..." = "cd ../..";

      # Git
      gst = "git status";
      ga = "git add";
      gc = "git commit";
      gp = "git push";
      gl = "git pull";
      gd = "git diff";
      gch = "git checkout";
      gb = "git branch";

      nr = "nix run";
      netscan = "nix run ~/Projects/atheon-config#scan --";
      update = "just --justfile ~/Projects/atheon-config/justfile upgrade";

      reload = "exec zsh";

      # Better defaults
      grep = "grep --color=auto";
      ll = "ls -lah";

      # Nix config
      nixconfig = "cd ~/Projects/atheon-config";

      k = "kubectl";
    };

    initContent = ''
      [ -f "$HOME/.config/ascii/boat.zsh" ] && source "$HOME/.config/ascii/boat.zsh"
    '';
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;

    settings = {
      format = "$username@$hostname:$directory$git_branch$git_status\n$character";

      username = {
        show_always = true;
        format = "[$user]($style)";
      };

      hostname = {
        ssh_only = false;
        format = "[$hostname]($style)";
      };

      directory = {
        truncation_length = 0;
        truncate_to_repo = false;
        format = "[$path]($style) ";
      };

      character = {
        success_symbol = "[>](bold green)";
        error_symbol = "[>](bold red)";
      };
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  xdg.configFile = {
    "ghostty/config".source = ./config/ghostty/config;
    "aerospace/aerospace.toml".source = ./config/aerospace/aerospace.toml;
    "opencode/AGENTS.md".text =
      builtins.readFile ./config/opencode/AGENTS.md + "\n" + builtins.readFile ./config/nova.md;
    "opencode/skills/api-design/SKILL.md".source = ./config/opencode/skills/api-design/SKILL.md;
    "opencode/skills/decisions/SKILL.md".source = ./config/opencode/skills/decisions/SKILL.md;
    "opencode/skills/simplify/SKILL.md".source = ./config/opencode/skills/simplify/SKILL.md;
    "opencode/skills/swarm/SKILL.md".source = ./config/opencode/skills/swarm/SKILL.md;
    "helix/config.toml".source = ./config/helix/config.toml;
    "tachyon/config.toml".source = ./config/tachyon/config.toml;
    "ascii/boat.zsh".source = ./config/boat.zsh;
  };
}
