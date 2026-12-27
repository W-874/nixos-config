{ modulesPath, ... }:

let
  btrfs = subvol: {
    device = "/dev/disk/by-uuid/dcfba647-9147-4c00-9685-998c87780e34";
    fsType = "btrfs";
    options = [ "subvol=${subvol}" ];
  };
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "uhci_hcd"
    "ehci_pci"
    "ata_piix"
    "firewire_ohci"
    "usb_storage"
    "sd_mod"
    "sdhci_pci"
  ];
  boot.kernelModules = [ "kvm-intel" ];
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  fileSystems = {
    "/" = btrfs "@";
    "/home" = btrfs "@home";
    "/nix" = btrfs "@nix";
    "/var/log" = btrfs "@log";
    "/.snapshots" = btrfs "@snapshots";

    "/efi" = {
      device = "/dev/disk/by-uuid/5992-4D2D";
      fsType = "vfat";
      options = [
        "umask=0077"
        "nosuid"
        "nodev"
        "noexec"
      ];
    };
  };
}
