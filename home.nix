{ pkgs, lib, ... }:

let
  # Only the optional adapters are pinned here. Homebrew owns the CLI.
  forest = pkgs.fetchFromGitHub {
    owner = "ch55secake";
    repo = "infinite-forest";
    rev = "21185fee7502821f0f287299fdccc968a0ab2323";
    hash = "sha256-2IStJtKuOm65QvsD5jg66q8J+fuB/CbtRY89CJfpCvU=";
  };
  agents = "${forest}/integrations";
  nova = "/opt/homebrew/opt/nova";
  novaBoat = pkgs.writeShellScript "nova-boat" ''
    export BOAT_BIN="$HOME/.ascii/bin/boat"
    exec ${pkgs.python3}/bin/python3 ${nova}/libexec/boat.py "$@"
  '';
  spock = pkgs.stdenvNoCC.mkDerivation {
    pname = "spock";
    version = "0.13.0";
    src = pkgs.fetchurl {
      url = "https://github.com/leostera/spock/releases/download/v0.13.0/spock-aarch64-apple-darwin.tar.gz";
      sha256 = "f3f295a930289638637a91cd6870f14bbe94c718957e8858905cc8a118b4f147";
    };
    sourceRoot = ".";
    installPhase = ''
      install -Dm755 spock $out/bin/spock
    '';
  };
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

  # Codex owns its mutable config and hook trust. Merge only our registrations.
  home.activation.inforest = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    codex=/opt/homebrew/bin/codex
    if [ -x "$codex" ] && ! "$codex" mcp get inforest --json >/dev/null 2>&1; then
      run "$codex" mcp add inforest -- /opt/homebrew/bin/inforest mcp
    fi
    run ${pkgs.python3}/bin/python3 ${./config/codex/merge-hooks.py} \
      "$HOME/.codex/hooks.json" ${agents}/codex/hooks.json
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

    # Codex follows linked skill directories, but skips individually linked SKILL.md files.
    ".agents/skills/inforest".source = "${agents}/skills/inforest";
    ".codex/hooks/inforest.py".source = "${agents}/codex/inforest.py";
    ".codex/AGENTS.md".source = pkgs.concatText "codex-agents.md" [
      ./config/nova.md
      "${agents}/AGENTS.md"
    ];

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
      export CAELUM_DEV_BUILDER="''${CAELUM_DEV_BUILDER:-nova}"
      if [[ -r ${nova}/libexec/agents/init.zsh ]]; then
        source ${nova}/libexec/agents/init.zsh
      fi
    '';

    shellAliases = {
      rebuild = "sudo nix run github:nix-darwin/nix-darwin#darwin-rebuild -- switch --flake ~/Projects/atheon-config";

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
      update = "cd ~/Projects/atheon-config && nix flake update && rebuild";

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
    "opencode/plugins/inforest.js".source = "${agents}/opencode/inforest.js";
    "opencode/AGENTS.md".source = pkgs.concatText "opencode-agents.md" [
      ./config/opencode/AGENTS.md
      ./config/nova.md
      "${agents}/AGENTS.md"
    ];
    "opencode/skills/api-design/SKILL.md".source = ./config/opencode/skills/api-design/SKILL.md;
    "opencode/skills/decisions/SKILL.md".source = ./config/opencode/skills/decisions/SKILL.md;
    "opencode/skills/simplify/SKILL.md".source = ./config/opencode/skills/simplify/SKILL.md;
    "opencode/skills/swarm/SKILL.md".source = ./config/opencode/skills/swarm/SKILL.md;
    "helix/config.toml".source = ./config/helix/config.toml;
    "tachyon/config.toml".source = ./config/tachyon/config.toml;
    "ascii/boat.zsh".source = ./config/boat.zsh;
  };

  programs.home-manager.enable = true;
}
