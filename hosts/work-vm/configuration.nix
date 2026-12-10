# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [ 
      ./hardware-configuration.nix
    ];
  
  # Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  
  # Networking
  networking.hostName = "work-vm";
  networking.networkmanager.enable = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Locale
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";

  # nix
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };
 
  nixpkgs.config.allowUnfree = true;

  # User 
  programs.fish.enable = true;
  
  users.users.walker874 = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.fish;
  };

  # VMware
  virtualisation.vmware.guest.enable = true;
  hardware.graphics.enable = true;
  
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

  # Memory
  zramSwap.enable = true;

  # BasicTools
  environment.systemPackages = with pkgs; [
    vim
    curl
    wget
    git
    nano
    neovim
    fastfetch
    btop
    ripgrep
    fd
    unzip
    pciutils
    usbutils
  ];

  # SSH
  programs.ssh.startAgent = true;

  services.openssh = {
    enable = true;
    settings = { 
      PermitRootLogin = "no";
      PasswordAuthentication = true;
    };
  };  

  system.stateVersion = "26.11"; # Did you read the comment?

}

