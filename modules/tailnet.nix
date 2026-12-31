{
  config,
  lib,
  pkgs,
  username,
  hostNames,
  ...
}:
let
  cfg = config.workstation.tailnet;
  prefixes = "100.64.0.0/10,fd7a:115c:a1e0::/48";
  authorize = file: ''from="${prefixes}" ${lib.removeSuffix "\n" (builtins.readFile file)}'';
  doctor = pkgs.writeShellApplication {
    name = "tailnet-doctor";
    runtimeInputs = with pkgs; [
      tailscale
      jq
      iproute2
      openssh
      systemd
      coreutils
      libressl.nc
      gawk
      gnugrep
    ];
    text = builtins.readFile ../scripts/tailnet-doctor.sh;
  };
in
{
  options.workstation.tailnet.enable = lib.mkEnableOption "peer OpenSSH over Tailscale";

  config = lib.mkIf cfg.enable {
    services.tailscale = {
      enable = true;
      openFirewall = true;
      useRoutingFeatures = "none";
      disableTaildrop = true;
      extraSetFlags = [
        "--accept-dns=false"
        "--accept-routes=false"
        "--ssh=false"
        "--advertise-exit-node=false"
        "--advertise-routes="
        "--exit-node="
        "--webclient=false"
      ];
    };

    # Fail closed before the daemon can accept traffic, including on restarts.
    systemd.services.tailscaled.serviceConfig.ExecStartPre =
      "${pkgs.nftables}/bin/nft -f ${./tailnet.nft}";
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

    services.openssh.extraConfig = lib.mkAfter ''
      Match Address ${prefixes}
        AuthenticationMethods publickey
        PubkeyAuthentication yes
        PasswordAuthentication no
        KbdInteractiveAuthentication no
        PermitRootLogin no
        AllowAgentForwarding no
        X11Forwarding no
        AllowTcpForwarding local
        AllowStreamLocalForwarding no
        GatewayPorts no
        PermitTunnel no
      Match all
    '';
    users.users.${username}.openssh.authorizedKeys.keys = map authorize (import ../keys);

    environment.systemPackages = [ doctor ];
    programs.ssh.extraConfig = ''
      Host ${lib.concatStringsSep " " hostNames}
        ProxyCommand ${lib.getExe doctor} --connect %n %p
        PreferredAuthentications publickey
        ForwardAgent no
        ForwardX11 no
        ConnectTimeout 12
      Host *
    '';
  };
}
