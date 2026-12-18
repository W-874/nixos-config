{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    godot
    blender
    vulkan-tools
    git-lfs

    gcc
    gnumake
    cmake
    ninja
    pkg-config
  ];
}
