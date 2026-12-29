{ lib, pkgs, ... }:

{
  programs = {
    linuxqq-wayland-fix = {
      enable = true;
      # Keep QQ independent of the launcher's default package and bundled plugins.
      inherit (pkgs) qq;
    };
    _1password-gui.enable = true;
    localsend = {
      enable = true;
      openFirewall = lib.mkDefault false;
    };

    steam.enable = true;
    gamemode.enable = true;
    gamescope.enable = true;

    appimage = {
      enable = true;
      binfmt = true;
    };
    nix-ld.enable = true;
  };

  services.flatpak.enable = true;
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
  };

  environment.systemPackages = with pkgs; [
    distrobox
    mangohud
    protonup-qt
  ];
}
