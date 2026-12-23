{ pkgs, ... }:

let
  # The stock Linux UI expects setuid. Use only the NixOS-managed core instead.
  sparkle = pkgs.sparkle.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./sparkle-nixos.patch ];
  });
in
{
  environment.systemPackages = [ sparkle ];

  users.groups.sparkle-tun.members = [ "walker874" ];
  security.wrappers.sparkle-mihomo = {
    source = "${pkgs.mihomo}/bin/mihomo";
    owner = "root";
    group = "sparkle-tun";
    permissions = "u+rx,g+x,o-rwx";
    capabilities = "cap_net_admin,cap_net_raw,cap_net_bind_service=+ep";
  };
}
