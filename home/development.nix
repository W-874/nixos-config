{ pkgs, ... }:

let
  system = pkgs.stdenv.hostPlatform.system;
  hashes = {
    x86_64-linux = "sha256-YnHLUmD5PA0cjop4u/YlI0fPc/WeInNMjhkF5IJlWGQ=";
    aarch64-linux = "sha256-evQs0uE0jBJ9eq3Uec5J9V04CivSi0H1EMH6priDan0=";
  };
  craft-anything =
    let
      pname = "craft-anything";
      version = "0.7.0";
      arch = pkgs.lib.removeSuffix "-linux" system;
      src = pkgs.fetchurl {
        url = "https://github.com/storytold/${pname}/releases/download/v${version}/${pname}-${version}-linux-${arch}.AppImage";
        hash = hashes.${system};
      };
      contents = pkgs.appimageTools.extract { inherit pname version src; };
    in
    pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        install -Dm644 ${contents}/ai.storyteller.craft-anything.desktop \
          "$out/share/applications/ai.storyteller.craft-anything.desktop"
        cp -r ${contents}/usr/share/icons "$out/share/"
      '';
    };
in
{
  home.packages =
    with pkgs;
    [
      # AI development
      chatgpt
      codex
      omp
      antigravity-hub
      antigravity-ide
      antigravity-cli
      cc-switch
    ]
    ++ lib.optional (builtins.hasAttr system hashes) craft-anything
    ++ [
      # Runtime
      nodejs
      bun
      uv
      python3

      # Development utilities
      gh
      lazygit
      delta
      eza
      tree
      jq
      nixd
      nixfmt
      vscode
      gdb
      clang-tools
      patchelf
      yq-go
      ghidra
      (pkgs.runCommand "ghidra-headless-compat" { } ''
        mkdir -p $out/bin
        ln -s ${pkgs.ghidra}/lib/ghidra/support/analyzeHeadless \
          $out/bin/analyzeHeadless
      '')
    ];

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };
}
