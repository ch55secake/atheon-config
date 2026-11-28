{
  description = "On-demand LAN discovery and network troubleshooting toolbox";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      each = f:
        nixpkgs.lib.genAttrs systems
          (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = each (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            nmap
            fping
            dnsutils
            whois
            mtr
            iperf3
            socat
            jq
            curl
            openssl
          ] ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            arp-scan
            masscan
          ];

          shellHook = ''
            echo "LAN toolbox: nmap, fping, dig, whois, mtr, iperf3, socat, jq, curl, openssl"
            echo "Try: scan 192.168.1.0/24"
          '';
        };
      });

      apps = each (pkgs: {
        scan = {
          type = "app";
          program = "${pkgs.writeShellApplication {
            name = "scan";
            runtimeInputs = with pkgs; [
              nmap
              gawk
              findutils
            ];
            text = ''
              target="''${1:-192.168.1.0/24}"

              echo "Host discovery: $target"
              nmap -sn "$target"

              echo
              echo "Quick TCP scan (top 100 ports, open only) on live hosts"
              nmap -sn -oG - "$target" \
                | awk '/Status: Up/ { print $2 }' \
                | xargs -r -n1 -P8 nmap -sT -T4 --top-ports 100 --open
            '';
          }}/bin/scan";
        };
      });

      formatter = each (pkgs: pkgs.nixfmt-rfc-style);
    };
}
