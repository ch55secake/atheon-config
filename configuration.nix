{ lib, pkgs, ... }:

let
  whitleyCA = ./certificates/whitley-ca.crt;
in
{
  nix.enable = false;

  nixpkgs.hostPlatform = "aarch64-darwin";

  users.users.oscar = {
    name = "oscar";
    home = "/Users/oscar";
  };

  system.primaryUser = "oscar";

  security.pki.certificateFiles = [ whitleyCA ];

  system.activationScripts.postActivation.text = lib.mkAfter ''
    if [[ ! -v DRY_RUN ]]; then
      keychain=/Library/Keychains/System.keychain
      fingerprint=$(/usr/bin/openssl x509 -in ${whitleyCA} -noout -sha256 -fingerprint | cut -d= -f2 | tr -d :)
      if ! /usr/bin/security find-certificate -a -Z "$keychain" | grep -Fx "SHA-256 hash: $fingerprint" >/dev/null; then
        /usr/bin/security add-trusted-cert -d -r trustRoot -p ssl -k "$keychain" ${whitleyCA}
      fi
    fi
  '';

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToControl = true;
  };

  system.defaults = {
    NSGlobalDomain = {
      AppleICUForce24HourTime = false;
      "com.apple.swipescrolldirection" = false;

      AppleWindowTabbingMode = "always";
    };

    dock = {
      autohide = true;
      show-recents = false;
      mru-spaces = false;
    };
  };

  environment.systemPackages = with pkgs; [
    vim
    curl
    wget
    jq
    ripgrep
    fd
  ];

  programs.zsh.enable = true;
  # Home Manager runs compinit after collecting the user's completions.
  programs.zsh.enableGlobalCompInit = false;

  homebrew = {
    enable = true;

    taps = [
      "anomalyco/tap"
      "ch55secake/tap"
      "nikitabobko/tap"
    ];

    brews = [
      "anomalyco/tap/opencode-v2"
      "ch55secake/tap/caelum-cli"
      "ch55secake/tap/nova"
      "ch55secake/tap/tachyon"
      "ch55secake/tap/conflux"
      "ch55secake/tap/inforest"
      "btop"
      "bat"
      "gh"
      "herdr"
      "hx"
      "nixfmt"
      "kubectl"
      "ansible"
    ];

    casks = [
      "ch55secake/tap/caelum"
      "ch55secake/tap/concerta"
      "ch55secake/tap/helios"
      "ch55secake/tap/vela"
      "ghostty"
      "rex-app"
      "pycharm"
      "goland"
      "nikitabobko/tap/aerospace"
      "tailscale-app"
      "rustrover"
      "vercel"
      "antigravity-cli"
      "t3-code"
      "codex"
    ];

    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "uninstall";
    };
  };

  system.stateVersion = 6;
}
