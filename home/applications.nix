{ pkgs, ... }:
{
  home.packages = with pkgs; [
    (callPackage ../pkgs/helium.nix { })
    wechat
    feishu
    discord
    keepassxc
    obsidian
    qbittorrent
    calibre
    onlyoffice-desktopeditors
    papers
    file-roller
  ];
  programs.google-chrome = {
    enable = true;
    commandLineArgs = [ "--ozone-platform=wayland" ];
  };
}
