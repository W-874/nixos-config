{ pkgs }:
pkgs.testers.runNixOSTest {
  name = "tailnet-firewall";
  nodes.machine = {
    imports = [ ../modules/tailnet.nix ];
    _module.args = {
      username = "tester";
      hostNames = [ "machine" ];
    };
    users.users.tester.isNormalUser = true;
    workstation.tailnet.enable = true;
    environment.systemPackages = [ pkgs.nftables ];
    services.openssh = {
      enable = true;
      ports = [
        22
        2222
      ];
    };
  };
  testScript = ''
    machine.start()
    machine.wait_for_unit("sshd.service")
    machine.wait_for_unit("tailscaled.service")
    machine.wait_until_succeeds("systemctl show tailscaled-set -p Result | grep Result=success && journalctl -b -u tailscaled-set | grep Finished", timeout=60)
    machine.succeed("nft list table inet workstation_tailnet")
    machine.succeed("systemctl stop tailscaled; ip netns add peer")
    machine.succeed("ip link add tailscale0 type veth peer name eth0 netns peer")
    machine.succeed("ip addr add 100.80.0.1/30 dev tailscale0; ip link set tailscale0 up")
    machine.succeed("ip -n peer addr add 100.80.0.2/30 dev eth0; ip -n peer link set eth0 up")
    machine.succeed("iptables -I INPUT -i tailscale0 -j ACCEPT")
    machine.succeed("ssh-keyscan -T 3 -p 2222 127.0.0.1")
    machine.succeed("ip netns exec peer ssh-keyscan -T 3 -p 22 100.80.0.1")
    # Offer only the public key. The VM must accept the offer but cannot sign.
    machine.succeed("cp ${../keys/yubikey.pub} /tmp/card.pub")
    offer = "ssh -vv -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes -o IdentityAgent=none -i /tmp/card.pub tester@100.80.0.1 true"
    machine.fail("ip netns exec peer " + offer + " 2>/tmp/offer")
    machine.succeed("grep -F 'Server accepts key:' /tmp/offer")
    machine.fail("ip netns exec peer ssh-keyscan -T 3 -p 2222 100.80.0.1")
  '';
}
