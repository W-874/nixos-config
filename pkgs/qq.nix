{
  lib,
  qq,
  fetchurl,
  jq,
}:

let
  url = "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.37/release/816b3c79/QQ_3.2.35_261103_amd64_01.deb";
in
qq.overrideAttrs {
  version = "3.2.35-2026-11-03";
  src = fetchurl {
    inherit url;
    hash = "sha256-feA4YjJ6u9FtonEwQTaYyVF3grJxlK/Fk7w6v5tV+aw=";
    nativeBuildInputs = [ jq ];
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
