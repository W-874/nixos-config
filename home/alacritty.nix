{ config, dotfilesDirectory, mutableDotfiles, pkgs, ... }:

{
  home.packages = [ pkgs.alacritty ];

  xdg.configFile."alacritty/alacritty.toml".source =
    if mutableDotfiles then
      config.lib.file.mkOutOfStoreSymlink "${dotfilesDirectory}/home/alacritty.toml"
    else
      ./alacritty.toml;
}
