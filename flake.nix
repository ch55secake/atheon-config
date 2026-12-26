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
        inforest = nixpkgs.legacyPackages.${system}.callPackage ./pkgs/inforest.nix { };
      });

      apps = nixpkgs.lib.genAttrs systems (system: {
        scan = network-tools.apps.${system}.scan;
      });

      devShells = nixpkgs.lib.genAttrs systems (system: {
        network = network-tools.devShells.${system}.default;
      });
    };
}
