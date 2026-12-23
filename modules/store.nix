{ lib, ... }:

{
  nix.settings = {
    auto-optimise-store = lib.mkDefault true;
    # Prefer CERNET MirrorZ; NixOS appends cache.nixos.org by default.
    substituters = [ "https://mirrors.cernet.edu.cn/nix-channels/store?priority=30" ];
  };

  nix.gc = {
    automatic = lib.mkDefault true;
    dates = lib.mkDefault "weekly";
    options = lib.mkDefault "--delete-older-than 30d";
  };
}
