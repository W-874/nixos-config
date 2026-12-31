{
  config,
  pkgs,
  username,
  ...
}:

{
  workstation.tailnet.enable = true;

  imports = [ ./hardware-configuration.nix ];

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    kernelPackages = pkgs.linuxPackages_latest;
  };

  zramSwap.enable = true;

  virtualisation.vmware.guest.enable = true;
  fileSystems."${config.users.users.${username}.home}/Downloads" = {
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
