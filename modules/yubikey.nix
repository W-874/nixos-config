{ pkgs, ... }:

{
  # The NixOS ykman module also enables pcscd, CCID and YubiKey udev rules.
  programs.yubikey-manager.enable = true;

  # Let pcscd own the reader instead of accessing it directly from scdaemon.
  environment.etc."gnupg/scdaemon.conf".text = ''
    disable-ccid
  '';

  # Use a single SSH agent for OpenPGP authentication subkeys.
  programs.ssh.startAgent = false;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
    pinentryPackage = pkgs.pinentry-qt;
  };
}
