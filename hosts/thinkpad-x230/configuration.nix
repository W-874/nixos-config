{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.resumeDevice = (builtins.head config.swapDevices).device;

  users.users.walker874 = {
    uid = 1000;
    extraGroups = [ "video" ];
  };
  security.sudo.wheelNeedsPassword = true;

  hardware.enableRedistributableFirmware = true;
  hardware.bluetooth.enable = true;
  services.thermald.enable = true;
  services.libinput.enable = true;

  # Preserve the existing LocalSend ingress policy on this host only.
  programs.localsend.openFirewall = true;

  system.stateVersion = "26.05";
}
