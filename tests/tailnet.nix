{
  lib,
  pkgs,
  nixosConfigurations,
}:
let
  configs = lib.mapAttrs (_: h: h.config) nixosConfigurations;
  active = lib.filterAttrs (_: c: c.workstation.tailnet.enable) configs;
  names = lib.attrNames active;
  authorizedFiles = map (
    n: active.${n}.environment.etc."ssh/authorized_keys.d/walker874".source
  ) names;
  reference = active.${lib.head names};
  sshd = c: c.environment.etc."ssh/sshd_config".source;
  check =
    name: c:
    let
      ts = c.services.tailscale;
      fw = c.networking.firewall;
      ssh = c.services.openssh;
    in
    assert lib.assertMsg (
      ssh.enable
      && ssh.openFirewall
      && ssh.ports == [ 22 ]
      && ssh.settings.PasswordAuthentication
      && !ssh.settings.KbdInteractiveAuthentication
      && ssh.settings.PermitRootLogin == "no"
      && lib.elem 22 fw.allowedTCPPorts
    ) "${name}: LAN SSH changed";
    if !c.workstation.tailnet.enable then
      !ts.enable
      && !(c.environment.etc ? "sparkle-tailnet-dns")
      && !(fw.interfaces ? tailscale0)
      && !(lib.hasInfix "--connect" c.programs.ssh.extraConfig)
    else
      ts.enable
      && (c.environment.etc ? "sparkle-tailnet-dns")
      && ts.openFirewall
      && ts.disableTaildrop
      && ts.useRoutingFeatures == "none"
      && ts.authKeyFile == null
      && ts.extraUpFlags == [ ]
      && ts.extraDaemonFlags == [ ]
      &&
        ts.extraSetFlags == [
          "--accept-dns=false"
          "--accept-routes=false"
          "--ssh=false"
          "--advertise-exit-node=false"
          "--advertise-routes="
          "--exit-node="
          "--webclient=false"
        ]
      && ts.interfaceName == "tailscale0"
      && fw.enable
      && lib.elem ts.port fw.allowedUDPPorts
      && !(lib.elem ts.interfaceName fw.trustedInterfaces)
      && fw.interfaces.tailscale0.allowedTCPPorts == [ 22 ]
      && fw.interfaces.tailscale0.allowedUDPPorts == [ ]
      && lib.hasInfix "tailnet.nft" c.systemd.services.tailscaled.serviceConfig.ExecStartPre
      && lib.elem "multi-user.target" c.systemd.services.tailscaled.wantedBy
      && sshd c == sshd reference
      && c.programs.ssh.extraConfig == reference.programs.ssh.extraConfig;
  disabled =
    (nixosConfigurations.${lib.head names}.extendModules {
      modules = [ { workstation.tailnet.enable = lib.mkForce false; } ];
    }).config;
  policy = builtins.fromJSON (builtins.readFile ../docs/tailscale-policy.hujson);
in
pkgs.runCommandLocal "tailnet-checks"
  {
    nativeBuildInputs = with pkgs; [
      openssh
      jq
    ];
  }
  (
    assert check "disabled" disabled;
    assert lib.all (n: lib.assertMsg (check n configs.${n}) "${n}: tailnet mismatch") (
      lib.attrNames configs
    );
    assert lib.all (n: builtins.match "[a-z0-9][a-z0-9-]*" n != null) names;
    assert
      policy.acls == [ ]
      && policy.ssh == [ ]
      &&
        policy.grants == [
          {
            src = [ "tag:computer" ];
            dst = [ "tag:computer" ];
            ip = [ "tcp:22" ];
          }
        ];
    ''
      for key in ${lib.escapeShellArgs (import ../keys)}; do
        ssh-keygen -lf "$key" >/dev/null
        grep -Eq '^(ssh-|ecdsa-|sk-)' "$key"
      done
      for file in ${lib.escapeShellArgs authorizedFiles}; do
        entry='from="100.64.0.0/10,fd7a:115c:a1e0::/48" '"$(cat ${../keys/yubikey.pub})"
        test "$(grep -Fxc "$entry" "$file")" = 1
      done
      # Disposable test host key in the isolated build directory only.
      ssh-keygen -q -t ed25519 -N "" -f host
      sed '/^HostKey /d' ${sshd reference} > server
      for addr in 100.80.0.2 fd7a:115c:a1e0::2 192.168.1.2; do
        sshd -T -f "$PWD/server" -h "$PWD/host" -C user=walker874,host=test,addr=$addr >effective
        grep -iqx 'permitrootlogin no' effective
        grep -iqx 'kbdinteractiveauthentication no' effective
        grep -iq '^subsystem sftp ' effective
        if [[ $addr == 192.* ]]; then
          grep -iqx 'passwordauthentication yes' effective
          grep -iqx 'authenticationmethods any' effective
        else
          grep -i '^authorizedkeysfile ' effective | grep -Fq '/etc/ssh/authorized_keys.d/%u'
          grep -i '^pubkeyacceptedalgorithms ' effective | grep -Eq '(^|[ ,])ssh-ed25519(,|$)'
          for setting in 'authenticationmethods publickey' 'pubkeyauthentication yes' 'passwordauthentication no' 'allowagentforwarding no' 'x11forwarding no' 'allowtcpforwarding local' 'allowstreamlocalforwarding no' 'gatewayports no' 'permittty yes'; do
            grep -iqx "$setting" effective
          done
        fi
      done
      # -F treats system Includes as user files and checks their ownership.
      sed "/^Include /d" ${reference.environment.etc."ssh/ssh_config".source} > ssh_config
      for host in ${lib.escapeShellArgs names}; do
        ssh -G -T -F ssh_config "$host" >client
        grep -iq '^proxycommand .*tailnet-doctor --connect %n %p$' client
      done
      bash ${./doctor.sh} ${../scripts/tailnet-doctor.sh}
      touch "$out"
    ''
  )
