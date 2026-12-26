{ pkgs, ... }:

{
  home.packages = with pkgs; [
    chatgpt
    codex
    antigravity-hub
    antigravity-ide
    antigravity-cli
    cc-switch

    nodejs
    bun
    uv
    python3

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
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
