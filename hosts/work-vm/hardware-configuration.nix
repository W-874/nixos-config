let
  btrfs = subvol: {
    device = "/dev/disk/by-uuid/d1c3f220-bdc1-4b1e-aecc-9634c9172f1d";
    fsType = "btrfs";
    options = [ "subvol=${subvol}" ];
  };
in
{
  boot.initrd.availableKernelModules = [
    "ata_piix"
    "mptspi"
    "uhci_hcd"
    "ehci_pci"
    "ahci"
    "sd_mod"
    "sr_mod"
  ];

  fileSystems = {
    "/" = btrfs "@";
    "/home" = btrfs "@home";
    "/nix" = btrfs "@nix";

    "/boot" = {
      device = "/dev/disk/by-uuid/FD69-3A6E";
      fsType = "vfat";
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };
  };
}
