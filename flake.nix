
{
  description = "Multi-host NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-master.url = "github:NixOS/nixpkgs/master";

    linuxqq-wayland-fix = {
      url = "github:yigexuanmu/linuxqq-wayland-fix-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, nixpkgs-master, home-manager, linuxqq-wayland-fix, ... }:
    let
      hosts = nixpkgs.lib.filterAttrs
        (name: kind: kind == "directory" && builtins.pathExists (./hosts + "/${name}/configuration.nix"))
        (builtins.readDir ./hosts);
      mkHost = name: _: nixpkgs.lib.nixosSystem {
        modules = [
          linuxqq-wayland-fix.nixosModules.default
          ./modules/workstation.nix
          home-manager.nixosModules.home-manager
          (./hosts + "/${name}/configuration.nix")
          ({ pkgs, ... }: {
            networking.hostName = name;
            home-manager.extraSpecialArgs.pkgsMaster = import nixpkgs-master {
              system = pkgs.stdenv.hostPlatform.system;
              config.allowUnfree = true;
            };
          })
        ];
      };
    in
    {
      nixosConfigurations = builtins.mapAttrs mkHost hosts;
    };
}
