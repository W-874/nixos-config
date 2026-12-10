{ pkgs, ... }:

{
  # Fcitx5-Rime deploys the schema on startup and keeps its user dictionary writable.
  xdg.dataFile = {
    "fcitx5/rime/default.custom.yaml".source = ./rime/default.custom.yaml;
    "fcitx5/rime/wanxiang.custom.yaml".source = ./rime/wanxiang.custom.yaml;

    "fcitx5/rime/wanxiang-lts-zh-hans.gram".source = pkgs.fetchurl {
      # Pin the release asset ID and contents because upstream replaces the LTS tag.
      name = "wanxiang-lts-zh-hans.gram";
      url = "https://api.github.com/repos/amzxyz/rime-wanxiang-data/releases/assets/850507589";
      curlOptsList = [ "-H" "Accept: application/octet-stream" ];
      hash = "sha256-ne6fkTXkbdlTz9TSM9Vm2DnyRHc4UD1gRyEbIxPvi/Y=";
    };
  };
}
