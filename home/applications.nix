{ pkgs, ... }:

{
  home.packages = with pkgs; [
    helium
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

    mpv
    ffmpeg-full
    imv
    darktable
    inkscape
  ];

  programs.google-chrome = {
    enable = true;
    commandLineArgs = [ "--ozone-platform=wayland" ];
  };
}
