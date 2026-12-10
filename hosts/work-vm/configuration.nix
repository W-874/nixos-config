{ pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "work-vm";
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  nix.settings.auto-optimise-store = true;
  zramSwap.enable = true;

  virtualisation.vmware.guest.enable = true;
  fileSystems."/home/walker874/Downloads" = {
    device = ".host:/Downloads";
    fsType = "fuse.vmhgfs-fuse";
    options = [
      "allow_other"
      "uid=1000"
      "gid=100"
      "nofail"
      "x-systemd.automount"
    ];
  };

  system.stateVersion = "26.11";
}
