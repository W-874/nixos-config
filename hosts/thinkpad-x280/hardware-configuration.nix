{ modulesPath, ... }:

let
  btrfs = subvol: {
    device = "/dev/disk/by-uuid/3f854fdc-a49b-4973-968d-a8653e0297b3";
    fsType = "btrfs";
    options = [
      "subvol=${subvol}"
      "compress=zstd:3"
    ];
  };
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "nvme"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-intel" ];
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  fileSystems = {
    "/" = btrfs "@";
    "/home" = btrfs "@home";
    "/nix" = btrfs "@nix";

    "/boot" = {
      device = "/dev/disk/by-uuid/185A-F162";
      fsType = "vfat";
      options = [
        "fmask=0177"
        "dmask=0077"
      ];
    };
  };
}
