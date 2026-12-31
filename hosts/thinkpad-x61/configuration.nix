{ pkgs, username, ... }:

{
  workstation.tailnet.enable = true;

  imports = [ ./hardware-configuration.nix ];

  boot = {
    loader = {
      grub.enable = false;
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      efi = {
        efiSysMountPoint = "/efi";
        # CrabEFI can boot EFI/BOOT/BOOTX64.EFI without a persistent BootOrder.
        canTouchEfiVariables = false;
      };
      timeout = 3;
    };
    kernelPackages = pkgs.linuxPackages_latest;
  };

  users.users.${username} = {
    uid = 1000;
    extraGroups = [ "video" ];
  };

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
