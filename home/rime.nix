{ pkgs, ... }:

{
  # Fcitx5-Rime deploys the schema on startup and keeps its user dictionary writable.
  xdg.dataFile = {
    "fcitx5/rime/default.custom.yaml".source = ./rime/default.custom.yaml;
    "fcitx5/rime/wanxiang.custom.yaml".source = ./rime/wanxiang.custom.yaml;

    "fcitx5/rime/wanxiang-lts-zh-hans.gram".source = pkgs.fetchurl {
      # The upstream LTS asset is replaced in place. Pin a dated snapshot instead.
      name = "wanxiang-lts-zh-hans.gram";
      url = "https://github.com/OrdChaos/RIME-LMDG.snapshot/releases/download/20261213225531/wanxiang-lts-zh-hans.gram";
      hash = "sha256-j68GaYigD90x4NgPIx4LjbjqePNBKzIUxwD9PrtTrw4=";
    };
  };
}
