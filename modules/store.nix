{ config, lib, ... }:

{
  options.my.network.chinaMirrors = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Use the USTC binary cache alongside the official Nix cache.";
  };

  config = {
    nix.settings = {
      auto-optimise-store = lib.mkDefault true;
      substituters = lib.mkIf config.my.network.chinaMirrors [
        "https://mirrors.ustc.edu.cn/nix-channels/store"
      ];
    };

    nix.gc = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault "weekly";
      options = lib.mkDefault "--delete-older-than 30d";
    };
  };
}
