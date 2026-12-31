{ pkgs, username, ... }:

{
  workstation.tailnet.enable = true;

  imports = [
    ./hardware-configuration.nix
    ../../modules/hardware/nvidia.nix
    ../../modules/secure-boot
  ];

  my.secureBoot = {
    mode = "secure-external";
    rootSubvolume = "@root";
    uuid = "4BE3-B395";
    partuuid = "c6281ba3-0cdc-4391-a829-939ed5fa3ed8";
    fingerprint = "fa3ecc19d5b952a42d484d1106e89b1ad53dd5638c666b7f5bea77e8d8303ef8";
  };

  boot.loader.efi.efiSysMountPoint = "/efi";
  boot.kernelPackages = pkgs.linuxPackages_latest;
  hardware.bluetooth.enable = true;
  zramSwap.enable = true;

  users.users.${username}.uid = 1000;
  system.stateVersion = "26.11";
}
