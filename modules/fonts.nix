{ pkgs, ... }:

let
  miSans = pkgs.runCommandLocal "misans" {
    src = pkgs.fetchurl {
      url = "https://hyperos.mi.com/font-download/MiSans.zip";
      hash = "sha256-tqofyCcDWSJhLfjt825WCbyhxUQeJc1XVyIEVpt7gdk=";
    };
    nativeBuildInputs = [ pkgs.unzip ];
    meta.license = pkgs.lib.licenses.unfree;
  } ''
    mkdir -p "$out/share/fonts/truetype"
    unzip -j "$src" 'MiSans/ttf/*.ttf' -d "$out/share/fonts/truetype"
  '';
in
{
  fonts.packages = with pkgs; [
    miSans
    jetbrains-mono
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
    sarasa-gothic
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
  ];

  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "MiSans" "Noto Sans" "Noto Sans CJK SC" ];
    serif = [ "Noto Serif" "Noto Serif CJK SC" ];
    monospace = [ "JetBrainsMono Nerd Font" "Sarasa Mono SC" "Symbols Nerd Font Mono" ];
    emoji = [ "Noto Color Emoji" ];
  };
}
