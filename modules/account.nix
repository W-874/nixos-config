{ pkgs, ... }:

{
  programs.fish.enable = true;
  users.users.walker874 = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.fish;
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.walker874 = import ../home;
  };
}
