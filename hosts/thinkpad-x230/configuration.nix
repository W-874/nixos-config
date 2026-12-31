{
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

  users.users.${username} = {
    uid = 1000;
    extraGroups = [ "video" ];
  };

  hardware.bluetooth.enable = true;
  services.thermald.enable = true;
  services.libinput.enable = true;

  # Only this host accepts inbound LocalSend transfers.
  programs.localsend.openFirewall = true;

  system.stateVersion = "26.05";
}
