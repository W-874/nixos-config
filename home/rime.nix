{ config, lib, pkgs, ... }:

let
  rimeAddon = pkgs.fcitx5-rime.override {
    rimeDataPkgs = with pkgs; [
      rime-data
      rime-wanxiang
    ];
  };

  rimeDir = "${config.xdg.dataHome}/fcitx5/rime";
in
{
  xdg.dataFile."fcitx5/rime/default.custom.yaml".source =
    ./rime/default.custom.yaml;

  home.activation.deployWanxiang =
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "${rimeDir}/build"

      $DRY_RUN_CMD ${pkgs.librime}/bin/rime_deployer --build \
        "${rimeDir}" \
        "${rimeAddon}/share/rime-data" \
        "${rimeDir}/build"
    '';
}
