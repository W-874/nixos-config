{
  workstation.tailnet.enable = true;

  imports = [
    ./hardware-configuration.nix
    ../../modules/hardware/nvidia.nix
  ];

  boot.loader = {
    efi = {
      efiSysMountPoint = "/efi";
      canTouchEfiVariables = true;
    };
    systemd-boot = {
      enable = true;
      xbootldrMountPoint = "/boot";
      configurationLimit = 3;
    };
  };

  zramSwap.enable = true;
  services.fstrim.enable = true;

  system.stateVersion = "26.11";
}
