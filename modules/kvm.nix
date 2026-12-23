# Opt in from a physical host's imports after confirming a need for local VMs.
{ ... }:
{
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  users.users.walker874.extraGroups = [ "libvirtd" ];
}
