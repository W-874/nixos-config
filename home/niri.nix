
{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    swaybg
    nautilus
    firefox
    adwaita-icon-theme
  ];

  xdg.configFile."niri/config.kdl".source = 
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/nixos-config/home/niri.kdl";
}

