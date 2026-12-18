{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    vim
    neovim
    curl
    wget
    git
    python312
    uv
    fastfetch
    btop
    ripgrep
    fd
    unzip
    pciutils
    usbutils
    zip
    _7zz
    file
    rsync
    aria2
    tmux
    nix-output-monitor
    nix-tree

    android-tools
    scrcpy
    libva-utils
    mesa-demos
    powertop
    smartmontools
    nvme-cli
    btrfs-progs
    gparted
    exfatprogs
    libmtp
  ];

  boot.supportedFilesystems = [ "ntfs" "exfat" ];
}
