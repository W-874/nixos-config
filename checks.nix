{
  lib,
  pkgs,
  nixosConfigurations,
  templates,
}:

let
  summarize =
    name: host:
    let
      inherit (host) config options;
      hm = config.home-manager;
      user = lib.head (lib.attrValues hm.users);
      account = config.users.users.${user.home.username};
      forcedFiles = lib.filterAttrs (_: file: file.enable && file.force) user.home.file;
      definitions = options.environment.systemPackages.definitionsWithLocations;
      from = directory: def: lib.hasPrefix "${toString directory}/" def.file;
      packagesFrom = predicate: lib.concatMap (d: d.value) (lib.filter predicate definitions);

      # Compare direct declarations separately from NixOS drivers and service dependencies.
      declared = packagesFrom (def: !(from (pkgs.path + "/nixos/modules") def));
      programs = packagesFrom (from (pkgs.path + "/nixos/modules/programs"));
      base = config.environment.corePackages ++ config.environment.defaultPackages;
      packages = map toString (declared ++ user.home.packages);
      # Fish is both the system login shell and a Home Manager program.
      installed = map toString (lib.remove pkgs.fish programs);

      # NixOS wraps Steam with the host's graphics libraries after merging its option.
      steam = config.programs.steam;
      steamWrappers = [
        steam.package
        steam.package.run
      ];
      programId = p: if lib.elem p steamWrappers then p.name else toString p;
    in
    assert lib.assertMsg (config.networking.hostName == name) "${name}: unexpected hostname";
    assert lib.assertMsg (
      hm.useGlobalPkgs
      && hm.useUserPackages
      && lib.length (lib.attrNames hm.users) == 1
      && lib.elem (toString ./modules) options.home-manager.users.files
    ) "${name}: missing shared Home Manager configuration";
    assert lib.assertMsg (
      forcedFiles == { }
    ) "${name}: Home Manager would overwrite ${lib.concatStringsSep ", " (lib.attrNames forcedFiles)}";
    assert lib.assertMsg (
      packagesFrom (from ./hosts) == [ ] && map toString account.packages == [ (toString user.home.path) ]
    ) "${name}: declare applications in a shared module";
    assert lib.assertMsg (
      lib.allUnique (packages ++ installed) && lib.intersectLists packages (map toString base) == [ ]
    ) "${name}: duplicate application declaration";
    {
      inherit (user.home) username;
      systemPackages = map toString (lib.filter (p: p.name != "tailnet-doctor") declared);
      basePackages = map toString base;
      systemPrograms = map programId programs;
      steamPackages = map toString (
        options.programs.steam.package.definitions ++ steam.extraPackages ++ steam.extraCompatPackages
      );
      homePackages = map toString user.home.packages;
      # Compare activation steps without the machine-specific UID guard in the final script.
      inherit (user.home) activation;
      homeFiles = user.home-files.drvPath;
      homeProfile = user.home.path.drvPath;
      fonts = map toString config.fonts.packages;
      inherit (config.fonts.fontconfig) defaultFonts;
      inherit (config.i18n) defaultLocale;
      inputMethod = {
        inherit (config.i18n.inputMethod) enable type;
        inherit (config.i18n.inputMethod.fcitx5) settings waylandFrontend;
        addons = map toString config.i18n.inputMethod.fcitx5.addons;
      };
      inherit (config.time) timeZone;
      ssh = {
        inherit (config.services.openssh) enable openFirewall ports;
        inherit (config.services.openssh.settings)
          PermitRootLogin
          PasswordAuthentication
          KbdInteractiveAuthentication
          ;
      };
    };

  summaries = lib.mapAttrs summarize nixosConfigurations;
  names = lib.attrNames summaries;
  referenceName = lib.head names;
  reference = summaries.${referenceName};
  checkHost =
    name:
    lib.all (
      field:
      lib.assertMsg (
        summaries.${name}.${field} == reference.${field}
      ) "${field} differs between ${name} and ${referenceName}"
    ) (lib.attrNames reference)
    && builtins.seq nixosConfigurations.${name}.config.system.build.toplevel.drvPath true;
in
{
  # Keep flake show cheap. Flake check forces the derivation even with --no-build.
  sparkle-dns = import ./tests/sparkle-dns.nix { inherit pkgs; };
  tailnet = import ./tests/tailnet.nix { inherit lib pkgs nixosConfigurations; };

  consistency = pkgs.runCommandLocal "workstation-consistency" { } (
    assert lib.assertMsg (names != [ ]) "No hosts discovered";
    assert lib.all checkHost names;
    assert lib.all (
      t:
      lib.all (file: builtins.pathExists (t.path + "/${file}")) [
        "flake.nix"
        "flake.lock"
        ".envrc"
        ".gitignore"
      ]
    ) (lib.attrValues templates);
    "touch $out"
  );

  lint =
    pkgs.runCommandLocal "nix-lint"
      {
        nativeBuildInputs = with pkgs; [
          nixfmt
          statix
          deadnix
        ];
      }
      ''
        cd ${./.}
        find . -name '*.nix' -print0 | xargs -0 nixfmt --check
        statix check .
        deadnix --fail .
        touch "$out"
      '';
}
