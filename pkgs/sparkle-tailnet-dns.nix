{ pkgs }:
let
  domains = [
    "tailscale.com"
    "tailscale.io"
    "ts.net"
  ];
  python = pkgs.python3.withPackages (p: [ p.ruamel-yaml ]);
in
pkgs.writeShellApplication {
  name = "sparkle-tailnet-dns";
  runtimeInputs = [
    pkgs.iproute2
    pkgs.procps
    pkgs.getent
    pkgs.coreutils
  ];
  text = ''
    limit=()
    if [[ $1 == sync ]]; then limit=(timeout -k 2s 12s); fi
    exec "''${limit[@]}" ${python}/bin/python3 -sBP ${../scripts/sparkle_dns.py} ${pkgs.lib.escapeShellArg (builtins.toJSON domains)} "$@"
  '';
  passthru = { inherit python domains; };
}
