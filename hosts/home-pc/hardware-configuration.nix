# Based on nixos-generate-config for the mounted home-pc target.
{ modulesPath, ... }:

let
  btrfs = subvol: {
    device = "/dev/disk/by-uuid/f180cf6c-17e6-4f21-b5d7-392690f5d53a";
    fsType = "btrfs";
    options = [ "subvol=${subvol}" "compress=zstd:1" "noatime" "discard=async" ];
  };
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" ];
  boot.kernelModules = [ "kvm-intel" ];
  hardware.cpu.intel.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  fileSystems = {
    "/" = btrfs "@root";
    "/home" = btrfs "@home";
    "/nix" = btrfs "@nix" // { neededForBoot = true; };
    "/var/log" = btrfs "@log";
    "/.snapshots" = btrfs "@snapshots";
  };
  swapDevices = [ ];
}
