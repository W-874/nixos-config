{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) mkOption types;
  cfg = config.my.secureBoot;
  external = cfg.mode == "secure-external";
  python = pkgs.python3.withPackages (p: [ p.pefile ]);
  settings = pkgs.writeText "uki-settings.json" (
    builtins.toJSON (
      cfg
      // {
        root = config.fileSystems."/".device;
        ukify = "${pkgs.systemdUkify}/lib/systemd/ukify";
        stub = "${config.systemd.package}/lib/systemd/boot/efi/linuxx64.efi.stub";
      }
    )
  );
  hook = pkgs.writeShellScript "install-signed-uki" ''
    export PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.util-linux
        pkgs.sbsigntool
        pkgs.openssl
        pkgs.binutils
        pkgs.nix
      ]
    }
    exec ${python}/bin/python3 -I ${./install.py} ${settings} "$1"
  '';
  str =
    default:
    mkOption {
      type = types.str;
      inherit default;
    };
in
{
  options.my.secureBoot = {
    mode = mkOption {
      type = types.enum [
        "standard"
        "secure"
        "secure-external"
      ];
      default = "standard";
    };
    manageSystemdBoot = mkOption {
      type = types.bool;
      default = !external;
    };
    prefix = str "nixos-${config.networking.hostName}";
    key = str "/var/lib/sbctl/keys/db/db.key";
    cert = str "/var/lib/sbctl/keys/db/db.pem";
    fingerprint = str "";
    rootSubvolume = str "";
    mount = str "/boot";
    uuid = str "";
    partuuid = str "";
    keep = mkOption {
      type = types.ints.positive;
      default = 3;
    };
    reserveMiB = mkOption {
      type = types.ints.unsigned;
      default = 256;
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.mode != "secure";
          message = "Managed Secure Boot is not implemented.";
        }
        {
          assertion = cfg.manageSystemdBoot == (!external);
          message = "Inconsistent systemd-boot ownership.";
        }
      ];
    }
    (lib.mkIf (cfg.mode == "standard") { boot.loader.systemd-boot.enable = true; })
    (lib.mkIf external {
      assertions = [
        {
          assertion =
            pkgs.stdenv.hostPlatform.isx86_64
            && cfg.uuid != ""
            && cfg.partuuid != ""
            && builtins.match "[a-z0-9][a-z0-9-]*" cfg.prefix != null
            && builtins.match "[A-Fa-f0-9]{64}" cfg.fingerprint != null
            && lib.hasPrefix "/dev/disk/by-uuid/" config.fileSystems."/".device;
          message = "External UKIs require x86_64, a UUID root, safe prefix, XBOOTLDR IDs and db SHA256.";
        }
      ];
      boot.loader = {
        grub.enable = false;
        systemd-boot.enable = false;
        efi.canTouchEfiVariables = false;
        external = {
          enable = true;
          installHook = hook;
        };
      };
      fileSystems.${cfg.mount} = {
        device = "/dev/disk/by-uuid/${cfg.uuid}";
        fsType = "vfat";
        options = [
          "umask=0077"
          "nosuid"
          "nodev"
          "noexec"
        ];
      };
      systemd.services.systemd-boot-update.enable = false;
    })
  ];
}
