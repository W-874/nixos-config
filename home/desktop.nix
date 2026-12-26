{
  config,
  osConfig,
  pkgs,
  ...
}:

let
  # Live editing opts out of generation rollback for the two main files.
  mutableDotfiles = false;
  dotfile =
    file:
    if mutableDotfiles then
      config.lib.file.mkOutOfStoreSymlink "${osConfig.programs.nh.flake}/home/${baseNameOf file}"
    else
      file;

  dmsBinds = pkgs.runCommand "dms-niri-binds.kdl" { } ''
    substitute ${osConfig.programs.dux-shell.package.src}/core/internal/config/embedded/niri-binds.kdl \
      "$out" --replace-fail '{{TERMINAL_COMMAND}}' alacritty
  '';
in
{
  home.packages = with pkgs; [
    alacritty
    swaybg
    adwaita-icon-theme
  ];

  xdg = {
    enable = true;
    configFile = {
      "alacritty/alacritty.toml".source = dotfile ./alacritty.toml;
      "niri/config.kdl".source = dotfile ./niri.kdl;
      # Do not take ownership of the writable dms/binds.kdl from older installs.
      "niri/dms-defaults.kdl".source = dmsBinds;

      # Home Manager otherwise overwrites regular files left by font installers.
      "fontconfig/conf.d/10-hm-fonts.conf".force = false;
      "fontconfig/conf.d/52-hm-default-fonts.conf".force = false;
    };
  };

  gtk = {
    enable = true;
    gtk3.theme.name = "adw-gtk3-dark";
  };

  fonts.fontconfig.enable = true;
}
