{ config, username, ... }:

let
  home = config.users.users.${username}.home;
  btrfs = label: subvol: {
    device = "/dev/disk/by-label/${label}";
    fsType = "btrfs";
    options = [
      "subvol=${subvol}"
      "compress=zstd:3"
      "noatime"
      "x-gvfs-hide"
    ];
  };
  fat = device: {
    inherit device;
    fsType = "vfat";
    options = [ "umask=0077" ];
  };
in
{
  boot.initrd.availableKernelModules = [
    "ahci"
    "sd_mod"
    "xhci_pci"
    "usb_storage"
    "uas"
    "usbhid"
  ];
  hardware.cpu.intel.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  fileSystems = {
    "/" = btrfs "WPCROOT" "@";
    "/nix" = (btrfs "WPCROOT" "@nix") // {
      neededForBoot = true;
    };
    "/efi" = fat "/dev/disk/by-partuuid/7db78d27-f9d7-11f1-8e58-3c7c3f2d78c6";
    "/boot" = fat "/dev/disk/by-label/WPCBOOT";
    "/home" = btrfs "WPCROOT" "@home";
    "/mnt/team" = {
      device = "//192.168.16.41/Team Shared Nas";
      fsType = "cifs";
      options = [
        "credentials=/etc/team-nas.credentials"
        "uid=1000"
        "gid=100"
        "file_mode=0600"
        "dir_mode=0700"
        "nosuid"
        "nodev"
        "_netdev"
        "nofail"
        "x-systemd.automount"
        "x-systemd.idle-timeout=600"
        "x-systemd.mount-timeout=15s"
        "x-gvfs-show"
        "x-gvfs-name=TeamNAS"
      ];
    };
    "/shared" = {
      device = "/dev/disk/by-uuid/6806A1DCF723C54E";
      fsType = "ntfs3";
      options = [
        "rw"
        "nofail"
        "noatime"
        "nosuid"
        "nodev"
        "windows_names"
        "uid=1000"
        "gid=100"
        "umask=0022"
        "x-gvfs-show"
        "x-gvfs-name=Windows-Projects"
        "x-systemd.automount"
        "x-systemd.idle-timeout=300"
      ];
    };

    "${home}/Projects" = btrfs "WPCDATA" "@projects";
    "${home}/Assets" = btrfs "WPCDATA" "@assets";
    "${home}/Models" = btrfs "WPCDATA" "@models";
    "${home}/Downloads" = btrfs "WPCDATA" "@downloads";
    "${home}/Documents" = btrfs "WPCDATA" "@documents";
    "${home}/Pictures" = btrfs "WPCDATA" "@pictures";
    "${home}/Videos" = btrfs "WPCDATA" "@videos";
    "${home}/VMs" = btrfs "WPCDATA" "@vms";
    "/.snapshots" = btrfs "WPCDATA" "@snapshots";
  };
}
