{ lib, pkgs, ... }:

{
  # The upstream module provides both QQ and its Wayland Fix launcher.
  programs.linuxqq-wayland-fix.enable = true;
  programs.localsend = {
    enable = true;
    openFirewall = lib.mkDefault false;
  };

  environment.systemPackages = with pkgs; [
    wechat
    keepassxc
    mpv
    ffmpeg-full
    imv
    papers
    file-roller
  ];
}
