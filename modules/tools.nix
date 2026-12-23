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

  environment.systemPackages = with pkgs; [
    xxd
    lm_sensors
    v4l-utils
    (pkgs.nvtop or pkgs.nvtopPackages.full)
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

  boot.supportedFilesystems = [
    "ntfs"
    "exfat"
  ];
}
