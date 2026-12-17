{ lib, pkgs, ... }:

{
  imports = [
    ./desktop.nix
    ./dms.nix
    ./compatibility.nix
    ./input-method.nix
    ./clash-verge.nix
    ./yubikey.nix
  ];

  networking.networkmanager.enable = lib.mkDefault true;
  time.timeZone = lib.mkDefault "Asia/Shanghai";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  programs.nh = {
    enable = true;
    flake = "/home/walker874/nixos-config";
  };

  programs.fish.enable = true;
  users.users.walker874 = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.fish;
  };

  services.openssh = {
    enable = lib.mkDefault true;
    settings = {
      PermitRootLogin = lib.mkDefault "no";
      PasswordAuthentication = lib.mkDefault true;
    };
  };

  environment.systemPackages = with pkgs; [
    vim
    neovim
    curl
    wget
    git
    fastfetch
    btop
    ripgrep
    fd
    unzip
    pciutils
    usbutils
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.walker874 = import ../home;
  };
}
