
{ config, pkgs, ... }:

{
  services.gnome.gcr-ssh-agent.enable = false;

  programs.niri.enable = true;

  hardware.graphics.enable = true;
  security.polkit.enable = true;
  security.rtkit.enable = true;

  services.dbus.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  environment.systemPackages = with pkgs; [
    xwayland-satellite
    wl-clipboard
    grim
    slurp
    brightnessctl
    playerctl
    pavucontrol
    libnotify
    bibata-cursors
    polkit_gnome
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
}

