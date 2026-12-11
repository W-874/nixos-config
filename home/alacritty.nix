{ config, dotfilesDirectory, pkgs, ... }:

{
  home.packages = [ pkgs.alacritty ];

  xdg.configFile."alacritty/alacritty.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDirectory}/home/alacritty.toml";
}
