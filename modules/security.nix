{ pkgs, ... }:

{
  security.sudo.wheelNeedsPassword = true;

  services.openssh.settings = {
    PermitRootLogin = "no";
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
  };

  # Let pcscd own the reader and use the OpenPGP authentication subkey for SSH.
  environment.etc."gnupg/scdaemon.conf".text = ''
    disable-ccid
  '';
  services.gnome.gcr-ssh-agent.enable = false;
  programs = {
    yubikey-manager.enable = true;
    ssh.startAgent = false;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
      pinentryPackage = pkgs.pinentry-qt;
    };
  };
}
