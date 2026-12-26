{
  config,
  pkgs,
  username,
  ...
}:

{
  programs = {
    niri.enable = true;
    xwayland.enable = true;
    hyprlock.enable = true;

    dux-shell = {
      enable = true;
      # SES owns the session. The greeter and niri defaults still use DMS.
      systemd.enable = false;
    };

    thunar = {
      enable = true;
      package = pkgs.ses-thunar;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-volman
      ];
    };
  };

  security.rtkit.enable = true;
  services = {
    displayManager.dux-greeter = {
      enable = true;
      compositor.name = "niri";
      configHome = config.users.users.${username}.home;
    };
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
    upower.enable = true;
    power-profiles-daemon.enable = true;
    gvfs.enable = true;
    tumbler.enable = true;
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  environment.systemPackages = with pkgs; [
    cliphist
    qt6.qtwayland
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
}
