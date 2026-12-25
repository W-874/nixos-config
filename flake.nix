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
      url = "github:yigexuanmu/linuxqq-wayland-fix-nix";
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
  };

  outputs =
    inputs@{
      nixpkgs,
      nixpkgs-master,
      nixpkgs-unstable,
      home-manager,
      linuxqq-wayland-fix,
      ...
    }:
    let
      hosts = nixpkgs.lib.filterAttrs (
        name: kind: kind == "directory" && builtins.pathExists (./hosts + "/${name}/configuration.nix")
      ) (builtins.readDir ./hosts);
      # Project templates are self-contained and also define the shared shells.
      system = "x86_64-linux";
      profiles = builtins.attrNames (
        nixpkgs.lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir ./templates)
      );
      template = name: ./templates + "/${name}";
      versions = import ./overlays/versions.nix { inherit nixpkgs-master nixpkgs-unstable; };
      tools = import nixpkgs {
        overlays = [ versions ];
        inherit system;
        config.allowUnfree = true;
      };
      mkHost =
        name: _:
        nixpkgs.lib.nixosSystem {
          modules = [
            linuxqq-wayland-fix.nixosModules.default
            ./modules/workstation.nix
            home-manager.nixosModules.home-manager
            (./hosts + "/${name}/configuration.nix")
            {
              networking.hostName = name;
              programs.niri.package = inputs.niri.packages.${system}.niri;
              nixpkgs.overlays = [ versions ];
	      home-manager.extraSpecialArgs = { inherit inputs; };
            }
          ];
        };
    in
    {
      nixosConfigurations = builtins.mapAttrs mkHost hosts;
      templates = nixpkgs.lib.genAttrs profiles (name: {
        path = template name;
        description = "${name} development environment for ${system}";
      });
      devShells.${system} = nixpkgs.lib.genAttrs profiles (
        name:
        let
          project = import (template name + "/flake.nix");
        in
        (project.outputs { inherit nixpkgs; }).devShells.${system}.default
      );
      packages.${system} = {
        inherit (tools)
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
