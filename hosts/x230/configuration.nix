{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "thinkpad-x230";
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.resumeDevice = (builtins.head config.swapDevices).device;

  nix.settings.substituters = [
    "https://mirrors.ustc.edu.cn/nix-channels/store"
    "https://cache.nixos.org"
  ];

  users.users.walker874 = {
    uid = 1000;
    extraGroups = [ "video" ];
  };
  security.sudo.wheelNeedsPassword = true;

  hardware.enableRedistributableFirmware = true;
  hardware.bluetooth.enable = true;
  services.thermald.enable = true;
  services.libinput.enable = true;

  services.gnome.gnome-keyring.enable = true;
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  services.udisks2.enable = true;
  programs.hyprlock.enable = true;
  programs.xwayland.enable = true;
  programs.localsend.enable = true;
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };
  programs.xfconf.enable = true;

  environment.etc."greetd/gtkgreet.css".source = ./gtkgreet.css;
  environment.etc."greetd/sway-config".text = ''
    xwayland disable
    output * bg #0d1117 solid_color
    exec ${pkgs.greetd.gtkgreet}/bin/gtkgreet -l -s /etc/greetd/gtkgreet.css -c ${pkgs.niri}/bin/niri-session
  '';
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.sway}/bin/sway --config /etc/greetd/sway-config";
      user = "greeter";
    };
  };

  fonts.packages = [ pkgs.noto-fonts-cjk-serif ];
  environment.systemPackages = with pkgs; [
    libva-utils
    mesa-demos
    powertop
    zip
    file
    file-roller
    xdg-user-dirs
    adw-gtk3
    papirus-icon-theme
    bibata-cursors
    nwg-look
    mpv
    ffmpeg-full
  ];

  system.stateVersion = "26.05";
}
