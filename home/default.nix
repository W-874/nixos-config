
{ config, pkgs, ... }:

{
  imports = [
    ./alacritty.nix
    ./fuzzel.nix
    ./niri.nix
    ./development.nix
    ./rime.nix
  ];

  home.username = "walker874";
  home.homeDirectory = "/home/walker874";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    fzf
    bat
    yazi
  ];

  programs.fish = {
    enable = true;

    shellAliases = {
      ll = "ls -lah";
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#work-vm";
      update = "nix flake update --flake ~/nixos-config";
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

