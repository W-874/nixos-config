
{
  description = "Multi-host NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }:
    let
      mkHost = hostModule: nixpkgs.lib.nixosSystem {
        modules = [
          ./modules/workstation.nix
          home-manager.nixosModules.home-manager
          hostModule
        ];
      };
    in
    {
      nixosConfigurations = {
        work-vm = mkHost ./hosts/work-vm/configuration.nix;
	work-pc = mkHost ./hosts/work-pc/configuration.nix;
        thinkpad-x230 = mkHost ./hosts/x230/configuration.nix;
        thinkpad-x280 = mkHost ./hosts/x280/configuration.nix;
      };
    };
}

