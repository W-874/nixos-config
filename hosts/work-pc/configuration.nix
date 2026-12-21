{ config, pkgs, ... }:
let
  btr = label: vol: {
    device = "/dev/disk/by-label/" + label;
    fsType = "btrfs";
    options = [ ("subvol=" + vol) "compress=zstd:3" "noatime" "x-gvfs-hide" ];
  };
  fat = device: { inherit device; fsType = "vfat"; options = [ "umask=0077" ]; };
in {
  nixpkgs.hostPlatform = "x86_64-linux";
  system.stateVersion = "26.11";
  boot.initrd.availableKernelModules = [ "ahci" "sd_mod" "xhci_pci" "usb_storage" "uas" "usbhid" ];
  hardware.cpu.intel.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };
  services.openssh.enable = false;
  zramSwap.enable = true;
  services.fstrim.enable = true;
  boot.loader = {
    efi = { efiSysMountPoint = "/efi"; canTouchEfiVariables = true; };
    systemd-boot = { enable = true; xbootldrMountPoint = "/boot"; configurationLimit = 3; };
  };
  environment.systemPackages = [ pkgs.cifs-utils ];
  fileSystems = {
    "/" = btr "WPCROOT" "@";
    "/nix" = (btr "WPCROOT" "@nix") // { neededForBoot = true; };
    "/efi" = fat "/dev/disk/by-partuuid/7db78d27-f9d7-11f1-8e58-3c7c3f2d78c6";
    "/boot" = fat "/dev/disk/by-label/WPCBOOT";
    "/home" = btr "WPCROOT" "@home";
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
    
    # HDD - Btrfs
    "/home/walker874/Projects" = btr "WPCDATA" "@projects";
    "/home/walker874/Assets" = btr "WPCDATA" "@assets";
    "/home/walker874/Models" = btr "WPCDATA" "@models";
    "/home/walker874/Downloads" = btr "WPCDATA" "@downloads";
    "/home/walker874/Documents" = btr "WPCDATA" "@documents";
    "/home/walker874/Pictures" = btr "WPCDATA" "@pictures";
    "/home/walker874/Videos" = btr "WPCDATA" "@videos";
    "/home/walker874/VMs" = btr "WPCDATA" "@vms";
    "/.snapshots" = btr "WPCDATA" "@snapshots";
  };
}
