{ pkgs }:
let
  tool = import ../pkgs/sparkle-tailnet-dns.nix { inherit pkgs; };
in
pkgs.runCommandLocal "sparkle-dns-tests"
  {
    nativeBuildInputs = [
      tool
      tool.python
      pkgs.mihomo
    ];
  }
  ''
    export HOME="$TMPDIR"
    cp ${../scripts/sparkle_dns.py} sparkle_dns.py
    cp ${./sparkle_dns.py} test.py
    python3 test.py '${builtins.toJSON tool.domains}'
    touch "$out"
  ''
