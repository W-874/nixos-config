{ lib, pkgs, ... }:

{
  # The upstream module provides both QQ and its Wayland Fix launcher.
  programs.linuxqq-wayland-fix = {
    enable = true;
    # Tencent removed the 3.2.34 amd64 deb. Drop this once nixpkgs catches up.
    qq =
      lib.mkIf
        (pkgs.stdenv.hostPlatform.system == "x86_64-linux" && pkgs.qq.version == "3.2.34-2026-09-24")
        (
          pkgs.qq.overrideAttrs {
            version = "3.2.35-2026-11-03";
            src = pkgs.fetchurl rec {
              url = "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.37/release/816b3c79/QQ_3.2.35_261103_amd64_01.deb";
              hash = "sha256-feA4YjJ6u9FtonEwQTaYyVF3grJxlK/Fk7w6v5tV+aw=";
              nativeBuildInputs = [ pkgs.jq ];
              netrcPhase = ''
                touch netrc
                signedUrl=$(
                  curl -fsS --retry 3 -X POST "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign" \
                    -H "Content-Type: application/json" \
                    -H 'x-oidb: {"uint32_command":"0x9b8e","uint32_service_type":1}' \
                    --data ${lib.escapeShellArg (builtins.toJSON { inherit url; })} | jq -er '.data.url'
                )
                urls=("$signedUrl")
              '';
            };
          }
        );
  };
  programs.localsend = {
    enable = true;
    openFirewall = lib.mkDefault false;
  };

  programs._1password-gui.enable = true;
}
