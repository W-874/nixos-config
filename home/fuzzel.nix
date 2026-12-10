
{ pkgs, ... }:

{
  programs.fuzzel = {
    enable = true;

    settings = {
      main = {
        font = "JetBrainsMono Nerd Font:size=11";
        terminal = "${pkgs.alacritty}/bin/alacritty";
        prompt = "❯ ";
        layer = "overlay";
        width = 40;
        lines = 12;
        horizontal-pad = 20;
        vertical-pad = 16;
        inner-pad = 8;
      };

      colors = {
        background = "1e1e2eff";
        text = "cdd6f4ff";
        match = "89b4faff";
        selection = "313244ff";
        selection-text = "cdd6f4ff";
        selection-match = "89b4faff";
        border = "89b4faff";
      };

      border = {
        width = 2;
        radius = 12;
      };
    };
  };
}

