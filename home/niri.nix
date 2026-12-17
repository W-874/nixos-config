{ config, dotfilesDirectory, mutableDotfiles, lib, osConfig, pkgs, ... }:

let
  dmsBinds = pkgs.runCommand "dms-niri-binds.kdl" { } ''
    substitute ${osConfig.programs.dux-shell.package.src}/core/internal/config/embedded/niri-binds.kdl \
      "$out" --replace-fail '{{TERMINAL_COMMAND}}' alacritty
  '';
  bindsPath = "${config.xdg.configHome}/niri/dms/binds.kdl";
in
{
  home.packages = with pkgs; [
    swaybg
    nautilus
    firefox
    adwaita-icon-theme
  ];

  xdg.configFile."niri/config.kdl".source =
    if mutableDotfiles then
      config.lib.file.mkOutOfStoreSymlink "${dotfilesDirectory}/home/niri.kdl"
    else
      ./niri.kdl;

  home.activation.seedDmsNiriBinds = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [[ ! -s ${lib.escapeShellArg bindsPath} && ! -L ${lib.escapeShellArg bindsPath} ]]; then
      run install -Dm0644 ${dmsBinds} ${lib.escapeShellArg bindsPath}
    fi
  '';
}

