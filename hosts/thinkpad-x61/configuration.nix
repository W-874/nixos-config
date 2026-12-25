{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    efiSupport = false;
    configurationLimit = 10;
  };

  boot.loader.timeout = 3;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  users.users.walker874 = {
    uid = 1000;
    extraGroups = [ "video" ];
  };

  security.sudo.wheelNeedsPassword = true;

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;
  hardware.bluetooth.enable = true;

  services.libinput.enable = true;
  services.fstrim.enable = true;

  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "lz4";
  };

  nix.settings = {
    max-jobs = 1;
    cores = 2;
  };

  system.stateVersion = "26.11";
}
