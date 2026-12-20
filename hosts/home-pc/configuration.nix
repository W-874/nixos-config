{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  # Build only. Leave Fedora's ESP, XBOOTLDR and Secure Boot untouched.
  boot.loader.grub.enable = false;
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = false;

  boot.kernelPackages = pkgs.linuxPackages;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  users.users.walker874.uid = 1000;
  zramSwap.enable = true;
  system.stateVersion = "26.11";
}
