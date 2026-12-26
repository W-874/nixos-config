{ modulesPath, ... }:

let
  swapDevice = "/dev/disk/by-uuid/41a47f95-b7b2-4dd9-b51a-4f6609995fde";
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "ehci_pci"
      "ahci"
      "usb_storage"
      "sd_mod"
      "sdhci_pci"
    ];
    kernelModules = [ "kvm-intel" ];
    resumeDevice = swapDevice;
  };

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/95080771-0d7f-4609-b1d9-e1adfa7dde89";
      fsType = "ext4";
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/71D7-25DD";
      fsType = "vfat";
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };
  };

  swapDevices = [ { device = swapDevice; } ];
}
