{ config, pkgs, ... }:

let
  username = "walker874";
in
{
  imports = [
    ./tools.nix
    ./applications.nix
    ./desktop.nix
    ./i18n.nix
    ./sparkle.nix
    ./security.nix
    ./tailnet.nix
  ];

  _module.args = { inherit username; };
  programs.fish.enable = true;
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    shell = pkgs.fish;
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.${username} = ../home;
  };

  networking.networkmanager.enable = true;
  time.timeZone = "Asia/Shanghai";

  programs.nh = {
    enable = true;
    flake = "${config.users.users.${username}.home}/nixos-config";
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      # priority 30 keeps CERNET ahead of the built-in cache.nixos.org.
      substituters = [ "https://mirrors.cernet.edu.cn/nix-channels/store?priority=30" ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };
}
