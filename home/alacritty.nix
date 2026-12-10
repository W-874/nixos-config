{ config, pkgs, ... }:

{
  home.packages = [ pkgs.alacritty ];

  xdg.configFile."alacritty/alacritty.toml".text = ''
    [general]
    import = [${builtins.toJSON "${config.xdg.configHome}/alacritty/dank-theme.toml"}]

    ${builtins.readFile ./alacritty.toml}
  '';
}
