{ pkgs, ... }:
{
  home.packages = with pkgs; [
    mpv
    ffmpeg-full
    imv
    darktable
    inkscape
  ];
}
