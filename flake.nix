{
  description = "macOS machine config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    network-tools = {
      url = "path:./network";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      network-tools,
      ...
    }:
    let
      systems = [ "aarch64-darwin" ];
    in
    {
      darwinConfigurations."atheon" = nix-darwin.lib.darwinSystem {
        modules = [
          ./configuration.nix

          home-manager.darwinModules.home-manager

          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;

            home-manager.users.oscar = import ./home.nix;
          }
        ];
      };

      packages = nixpkgs.lib.genAttrs systems (system: {
        nova = nixpkgs.legacyPackages.${system}.callPackage ./nova.nix { };
      });

      checks = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          shell = self.darwinConfigurations.atheon.config.home-manager.users.oscar.programs.zsh;
        in
        {
          nova-boat = pkgs.runCommandLocal "nova-boat" { } ''
            ${pkgs.python3}/bin/python3 ${./tests/nova-boat.py} ${./config/nova-boat.py}
            touch "$out"
          '';
          nova-routing =
            pkgs.runCommandLocal "nova-routing"
              {
                nativeBuildInputs = [
                  pkgs.gitMinimal
                  pkgs.zsh
                ];
              }
              ''
                ln -s ${pkgs.writeText "zshenv" shell.envExtra} .zshenv
                zsh -f ${./tests/nova.zsh}
                touch "$out"
              '';
        }
      );

      apps = nixpkgs.lib.genAttrs systems (system: {
        scan = network-tools.apps.${system}.scan;
      });

      devShells = nixpkgs.lib.genAttrs systems (system: {
        network = network-tools.devShells.${system}.default;
      });
    };
}
