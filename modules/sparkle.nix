{
  config,
  lib,
  pkgs,
  username,
  ...
}:

{
  environment.systemPackages = [ pkgs.sparkle ];
  environment.etc."sparkle-tailnet-dns" = lib.mkIf config.workstation.tailnet.enable {
    source = lib.getExe (import ../pkgs/sparkle-tailnet-dns.nix { inherit pkgs; });
  };

  users.groups.sparkle-tun.members = [ username ];
  security.wrappers.sparkle-mihomo = {
    source = "${pkgs.mihomo}/bin/mihomo";
    owner = "root";
    group = "sparkle-tun";
    permissions = "u+rx,g+x,o-rwx";
    capabilities = "cap_net_admin,cap_net_raw,cap_net_bind_service=+ep";
  };
}
