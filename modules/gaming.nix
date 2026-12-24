{ pkgs, ... }:

{
  # Steam also enables 32-bit graphics support on x86_64.
  programs.steam.enable = true;
  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
  ];
}
