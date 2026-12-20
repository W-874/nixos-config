
{
  description = "Multi-host NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    linuxqq-wayland-fix = {
      url = "github:yigexuanmu/linuxqq-wayland-fix-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-unstable = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, nixpkgs-unstable, home-manager, home-manager-unstable, linuxqq-wayland-fix, ... }:
    let
      hosts = nixpkgs.lib.filterAttrs
        (name: kind: kind == "directory" && builtins.pathExists (./hosts + "/${name}/configuration.nix"))
        (builtins.readDir ./hosts);
      mkHost = name: _:
        let
          unstable = name == "home-pc";
          systemPkgs = if unstable then nixpkgs-unstable else nixpkgs;
          hm = if unstable then home-manager-unstable else home-manager;
        in systemPkgs.lib.nixosSystem {
          modules = [
            linuxqq-wayland-fix.nixosModules.default
            ./modules/workstation.nix
            hm.nixosModules.home-manager
            (./hosts + "/${name}/configuration.nix")
            ({ pkgs, ... }: {
              networking.hostName = name;
              home-manager.extraSpecialArgs.pkgsUnstable = if unstable then pkgs else import nixpkgs-unstable {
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
