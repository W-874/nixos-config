{ config, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ../../modules/secure-boot ];

  my.secureBoot = {
    mode = "secure-external";
    rootSubvolume = "@root";
    uuid = "4BE3-B395";
    partuuid = "c6281ba3-0cdc-4391-a829-939ed5fa3ed8";
    fingerprint = "fa3ecc19d5b952a42d484d1106e89b1ad53dd5638c666b7f5bea77e8d8303ef8";
  };
  boot.loader.efi.efiSysMountPoint = "/efi";
  fileSystems."/efi" = {
    device = "/dev/disk/by-uuid/5992-8D93";
    fsType = "vfat";
    noCheck = true; # Leave ESP maintenance to Fedora.
    options = [ "rw" "umask=0077" "nosuid" "nodev" "noexec" ];
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;
  hardware.bluetooth.enable = true;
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
