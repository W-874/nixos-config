{ pkgs, ... }:

{
  services.flatpak.enable = true;
  
  programs.appimage = {
        enable = true;
	binfmt = true;
   };

  programs.nix-ld.enable = true;

  programs.nh.enable = true;

  virtualisation.podman = {
	enable = true;
	dockerCompat = true;
  };

  environment.systemPackages = with pkgs; [
        distrobox
    ];
}
