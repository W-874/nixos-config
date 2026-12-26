{ ses, pkgs, ... }:

{
  imports = [
    ses.homeManagerModules.default
  ];

  programs.ses = {
    enable = true;
    systemd.enable = true;

    fontPackages = with pkgs; [
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      noto-fonts-cjk-sans
    ];

    settings = {
      version = 2;

      modules = {
        wallpaper = {
          enable = true;
          mode = "fill";
          color = "#000000";
          # Change the image with ses wallpaper set.
        };

        tray.enable = true;
        notifications.enable = true;
        clipboard.enable = true;
        launcher.enable = true;
        osd.enable = true;
        media.enable = true;
        calendar.enable = true;
      };

      theme = {
        font = "JetBrains Mono";
        cjkFont = "Noto Sans CJK SC";
        iconFont = "JetBrainsMono Nerd Font";
        accent = "#7dcfff";
        background = "#000000";
        radius = 0;
      };

      layout = {
        height = 26;
        left = [
          "launcher"
          "workspaces"
          "window-title"
        ];
        center = [ "clock" ];
        right = [
          "tray"
          "bluetooth"
          "network"
          "audio"
          "brightness"
          "battery"
          "control-center"
          "power"
        ];

        control-center = [
          "microphone"
          "clipboard"
          "lock"
          "night-light"
        ];
        hidden = [
          "calendar"
          "media"
          "notifications"
        ];
      };
    };
  };
}
