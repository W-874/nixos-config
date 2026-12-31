{
  description = "Multi-host NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-master.url = "github:NixOS/nixpkgs/master";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    niri = {
      url = "git+https://github.com/niri-wm/niri.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    linuxqq-wayland-fix = {
      url = "github:SHORiN-KiWATA/linuxqq-wayland-fix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ses = {
      url = "github:W-874/Serial-Experiments-Shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-kernels.url = "github:W-874/nix-kernels/2af1d54792341ea014cfc293ffa17923bd2ddf1b";
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      linuxqq-wayland-fix,
      ses,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (import ./overlays/versions.nix { inherit (inputs) nixpkgs-master nixpkgs-unstable niri; })
          (import ./pkgs)
        ];
      };

      hosts = lib.filterAttrs (
        name: kind: kind == "directory" && builtins.pathExists (./hosts + "/${name}/configuration.nix")
      ) (builtins.readDir ./hosts);

      mkHost =
        name: _:
        lib.nixosSystem {
          modules = [
            nixpkgs.nixosModules.readOnlyPkgs
            home-manager.nixosModules.home-manager
            linuxqq-wayland-fix.nixosModules.default
            ./modules
            (./hosts + "/${name}/configuration.nix")
            {
              nixpkgs.pkgs = pkgs;
              networking.hostName = name;
              home-manager.extraSpecialArgs = { inherit ses; };
            }
          ];
          specialArgs = {
            inherit inputs;
            hostNames = lib.attrNames (
              lib.filterAttrs (_: h: h.config.workstation.tailnet.enable) nixosConfigurations
            );
          };
        };

      nixosConfigurations = lib.mapAttrs mkHost hosts;

      projects = lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir ./templates);
      templates = lib.mapAttrs (name: _: {
        path = ./templates + "/${name}";
        description = "${name} development environment for ${system}";
      }) projects;
    in
    {
      inherit nixosConfigurations templates;
      checks.${system} = import ./checks.nix {
        inherit
          lib
          pkgs
          nixosConfigurations
          templates
          ;
      };
      formatter.${system} = pkgs.nixfmt;

      devShells.${system} = lib.mapAttrs (
        _: template:
        let
          project = import (template.path + "/flake.nix");
        in
        (project.outputs { inherit nixpkgs; }).devShells.${system}.default
      ) templates;

      packages.${system} = {
        tailnet-vm = import ./tests/tailnet-vm.nix { inherit pkgs; };
        inherit (pkgs)
          firefox
          blender
          unityhub
          kicad
          ghidra
          obs-studio
          android-studio
          ollama
          ollama-cuda
          godot_4_8
          podman-compose
          ;
      };
    };
}
