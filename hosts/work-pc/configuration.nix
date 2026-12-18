{ config, lib, pkgs, ... }:
let
  btr = label: vol: {
    device = "/dev/disk/by-label/" + label;
    fsType = "btrfs";
    options = [ ("subvol=" + vol) "compress=zstd:3" "noatime" ];
  };
  fat = device: { inherit device; fsType = "vfat"; options = [ "umask=0077" ]; };
in {
  networking.hostName = "work-pc";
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
  programs.nh.flake = "/home/walker874/nixos-config";
  environment.systemPackages = with pkgs; [
    godot blender vulkan-tools mesa-demos git-lfs gcc gnumake cmake
    ninja pkg-config btrfs-progs
  ];
  home-manager.users.walker874 = {
    xdg.configFile."niri/config.kdl".source = lib.mkForce ../../home/niri.kdl;
    xdg.configFile."alacritty/alacritty.toml".source = lib.mkForce ../../home/alacritty.toml;
  };
  boot.loader = {
    efi = { efiSysMountPoint = "/efi"; canTouchEfiVariables = true; };
    systemd-boot = { enable = true; xbootldrMountPoint = "/boot"; configurationLimit = 3; };
  };
  fileSystems = {
    "/" = btr "WPCROOT" "@";
    "/nix" = (btr "WPCROOT" "@nix") // { neededForBoot = true; };
    "/efi" = fat "/dev/disk/by-partuuid/7db78d27-f9d7-11f1-8e58-3c7c3f2d78c6";
    "/boot" = fat "/dev/disk/by-label/WPCBOOT";
    "/home" = btr "WPCROOT" "@home";
    "/shared" = {
      device = "/dev/disk/by-uuid/6806A1DCF723C54E";
      fsType = "ntfs3";
      options = [ "ro" "noauto" "nofail" "noexec" "nosuid" "nodev" "windows_names" "umask=0077" ];
    };
  };
}
