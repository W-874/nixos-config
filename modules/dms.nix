{ pkgs, ... }:

{
  programs.dux-shell = {
    enable = true;
    systemd.enable = false;
  };

  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
    configHome = "/home/walker874";
  };

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  environment.systemPackages = with pkgs; [
    cliphist
    qt6.qtwayland
  ];
}
