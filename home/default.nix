
{ config, lib, pkgs, ... }:

{
  imports = [
    ./alacritty.nix
    ./fuzzel.nix
    ./niri.nix
    ./development.nix
    ./rime.nix
  ];

  home.stateVersion = "26.11";

  # Set this Home Manager argument to true for live editing in the checkout.
  _module.args.mutableDotfiles = lib.mkDefault false;
  _module.args.dotfilesDirectory = lib.mkDefault "${config.home.homeDirectory}/nixos-config";

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    fzf
    bat
    yazi
  ];

  programs.fish = {
    enable = true;

    shellAbbrs = {
      nrs = "nh os switch";
      nrb = "nh os build";
      nrt = "nh os test";
      nru = "nh os switch -u";
      nri = "nh os info";
    };

    shellAliases = {
      ll = "ls -lah";
    };

    interactiveShellInit = ''
      set fish_greeting
    '';
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.google-chrome = {
    enable = true;
    commandLineArgs = [
      "--ozone-platform=wayland"
    ];
  };

  xdg.enable = true;
}

