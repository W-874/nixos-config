{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # AI development
    chatgpt
    codex
    omp
    antigravity-hub
    antigravity-ide
    antigravity-cli
    cc-switch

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
  ];

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };
}
