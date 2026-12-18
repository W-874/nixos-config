{ pkgs, pkgsUnstable, ... }:

{
  home.packages = with pkgs; [
    # AI development
    chatgpt
    pkgsUnstable.codex
    omp
    pkgsUnstable.antigravity-hub
    pkgsUnstable.antigravity-ide
    pkgsUnstable.antigravity-cli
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
