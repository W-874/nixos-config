{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    godot
    vulkan-tools
    git-lfs

    gcc
    gnumake
    cmake
    ninja
    pkg-config
  ];
}
