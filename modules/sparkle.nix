{ pkgs, username, ... }:

{
  environment.systemPackages = [ pkgs.sparkle ];

  users.groups.sparkle-tun.members = [ username ];
  security.wrappers.sparkle-mihomo = {
    source = "${pkgs.mihomo}/bin/mihomo";
    owner = "root";
    group = "sparkle-tun";
    permissions = "u+rx,g+x,o-rwx";
    capabilities = "cap_net_admin,cap_net_raw,cap_net_bind_service=+ep";
  };
}
