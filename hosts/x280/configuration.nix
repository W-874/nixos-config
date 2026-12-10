{ pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "thinkpad-x280";
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  zramSwap.enable = true;

  hardware.enableRedistributableFirmware = true;
  hardware.bluetooth.enable = true;
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  services.thermald.enable = true;

  environment.systemPackages = [ pkgs.libva-utils ];

  system.stateVersion = "26.11";
}
