{
  description = "Personal machine configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      nix-darwin,
      mattpocock-skills,
      ...
    }:
    let
      inventory = import ./lib/inventory.nix;
      specialArgsFor = hostName: hostConfig: {
        inherit hostName hostConfig;
        user = inventory.user // {
          name = hostConfig.userName;
        };
      };
      homeModule =
        hostConfig:
        let
          unstable = import nixpkgs-unstable {
            inherit (hostConfig) system;
            config.allowUnfreePackages = [ "claude-code" ];
          };
        in
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "before-home-manager";
            extraSpecialArgs = {
              inherit hostConfig;
              user = inventory.user // {
                name = hostConfig.userName;
              };
              inherit (unstable)
                claude-code
                neovim
                proton-pass
                proton-pass-cli
                ;
              inherit mattpocock-skills;
            };
            users.${hostConfig.userName} = import hostConfig.homeModule;
          };
        };
    in
    {
      nixosConfigurations = builtins.mapAttrs (
        hostName: hostConfig:
        nixpkgs.lib.nixosSystem {
          system = hostConfig.system;
          specialArgs = specialArgsFor hostName hostConfig;
          modules = [
            home-manager.nixosModules.home-manager
            (homeModule hostConfig)
            hostConfig.module
          ];
        }
      ) inventory.nixosHosts;
      packages.x86_64-linux.update-albion =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.writeShellApplication {
          name = "update-albion";
          runtimeInputs = [
            pkgs.curl
            pkgs.jq
            pkgs.libxml2
          ];
          text = builtins.readFile ./pkgs/albion-online/update.sh;
        };
      darwinConfigurations = builtins.mapAttrs (
        hostName: hostConfig:
        nix-darwin.lib.darwinSystem {
          specialArgs = specialArgsFor hostName hostConfig;
          modules = [
            { nixpkgs.hostPlatform = hostConfig.system; }
            home-manager.darwinModules.home-manager
            (homeModule hostConfig)
            hostConfig.module
          ];
        }
      ) inventory.darwinHosts;
    };
}
