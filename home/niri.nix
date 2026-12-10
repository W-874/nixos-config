
{ pkgs, ... }:

{
  home.packages = with pkgs; [
    swaybg
    nautilus
    firefox
    adwaita-icon-theme
  ];

  xdg.configFile."niri/config.kdl".source = ./niri.kdl;
}

