{ pkgs, ... }:

{
  programs.nano.enable = false;
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };
  environment.variables.VISUAL = "nvim";

  boot.supportedFilesystems = [
    "ntfs"
    "exfat"
  ];

  environment.systemPackages = with pkgs; [
    godot
    vulkan-tools
    git-lfs
    gcc
    gnumake
    cmake
    ninja
    pkg-config

    xxd
    wget
    git
    fastfetch
    btop
    ripgrep
    fd
    unzip
    zip
    _7zz
    file
    aria2
    tmux
    nix-output-monitor
    nix-tree

    lm_sensors
    v4l-utils
    nvtopPackages.full
    pciutils
    usbutils
    android-tools
    scrcpy
    libva-utils
    mesa-demos
    powertop
    smartmontools
    nvme-cli
    # Keep the recovery tools available even on hosts without a Btrfs mount.
    btrfs-progs
    gparted
    libmtp
  ];
}
