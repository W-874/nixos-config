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
    zellij

    # Working
    feishu
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
