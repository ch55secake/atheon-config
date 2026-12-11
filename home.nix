{ pkgs, ... }:

let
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

  home.file = {
    # Silence the macOS login message
    ".hushlogin".text = "";

    # SSH keys trusted for Git signature verification
    ".config/git/allowed_signers".text = ''
      oscardjbackup@gmail.com ${builtins.readFile ./keys/oscar.pub}
    '';
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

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

        SetEnv = {
          TERM = "xterm-256color";
        };
      };

      "aegis-ts" = {
        HostName = "aegis.tail480d66.ts.net";
        User = "oscar";
        IdentityFile = "/Users/oscar/.ssh/mac-mini";
        IdentitiesOnly = true;

        SetEnv = {
          TERM = "xterm-256color";
        };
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
    "opencode/AGENTS.md".source = ./config/opencode/AGENTS.md;
    "opencode/skills/api-design/SKILL.md".source = ./config/opencode/skills/api-design/SKILL.md;
    "opencode/skills/decisions/SKILL.md".source = ./config/opencode/skills/decisions/SKILL.md;
    "opencode/skills/simplify/SKILL.md".source = ./config/opencode/skills/simplify/SKILL.md;
    "opencode/skills/swarm/SKILL.md".source = ./config/opencode/skills/swarm/SKILL.md;
    "helix/config.toml".source = ./config/helix/config.toml;
    "ascii/boat.zsh".source = ./config/boat.zsh;
  };

  programs.home-manager.enable = true;
}
