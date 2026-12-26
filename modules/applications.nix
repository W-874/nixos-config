{ lib, ... }:

{
  programs.linuxqq-wayland-fix.enable = true;
  programs.localsend = {
    enable = true;
    openFirewall = lib.mkDefault false;
  };

  programs._1password-gui.enable = true;
}
