{ config, inputs, dotfilesDirectory, mutableDotfiles, pkgs, ... }:

{
  home.packages = [ pkgs.alacritty ];

  xdg.configFile."alacritty/ses.toml".source = inputs.ses.lib.exportTheme {
    inherit pkgs;
    package = config.programs.ses.package;
    configFile = config.xdg.configFile."ses/config.toml".source;
    template = "${inputs.ses}/examples/themes/alacritty.toml.tmpl";
  };

  xdg.configFile."alacritty/alacritty.toml".source =
    if mutableDotfiles then
      config.lib.file.mkOutOfStoreSymlink "${dotfilesDirectory}/home/alacritty.toml"
    else
      ./alacritty.toml;
}
