
{
  description = "Multi-host NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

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
    { nixpkgs, home-manager, linuxqq-wayland-fix, ... }:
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
          { networking.hostName = name; }
        ];
      };
    in
    {
      nixosConfigurations = builtins.mapAttrs mkHost hosts;
    };
}
