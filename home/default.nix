{ pkgs, ... }:

{
  imports = [
    ./applications.nix
    ./development.nix
    ./desktop.nix
    ./fastfetch
    ./fuzzel.nix
    ./rime.nix
    ./ses.nix
  ];

  home.stateVersion = "26.11";
  home.packages = with pkgs; [
    fzf
    bat
    yazi
  ];

  programs = {
    home-manager.enable = true;
    zoxide.enable = true;
    starship.enable = true;
    fish = {
      enable = true;
      shellAbbrs = {
        nrs = "nh os switch";
        nrb = "nh os build";
        nrt = "nh os test";
        nru = "nh os switch -u";
        nri = "nh os info";
      };
      shellAliases.ll = "ls -lah";
      interactiveShellInit = ''
        set fish_greeting
      '';
    };
  };
}
