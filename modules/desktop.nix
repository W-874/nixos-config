
{ pkgs, ... }:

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
    adw-gtk3
    papirus-icon-theme
    nwg-look
    xdg-user-dirs
    hyprpicker
    satty
    wf-recorder
    polkit_gnome
  ];

  services.gnome.gnome-keyring.enable = true;
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  services.udisks2.enable = true;
  programs.hyprlock.enable = true;
  programs.xwayland.enable = true;
  programs.thunar = {
    package = import ./ses-thunar { inherit pkgs; };
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };
  programs.xfconf.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
}

