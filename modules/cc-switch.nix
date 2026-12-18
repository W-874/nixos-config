# Import from modules/workstation.nix. Home Manager uses the global package set.
{ ... }:

{
  nixpkgs.overlays = [
    (_final: prev:
      let
        version = "4.0.57";
        releases = {
          x86_64-linux = {
            arch = "x86_64";
            hash = "sha256-Fra6iEuIg63a/ubMYJM/bX+8ICsJbDuibT+iIlPNdjg=";
          };
          aarch64-linux = {
            arch = "arm64";
            hash = "sha256-ZLJuf9BWbZOcZPZ+WgktEu0h5JmPaY8/8WMOfWFGBh4=";
          };
        };
        system = prev.stdenv.hostPlatform.system;
        release = releases.${system};
      in
      prev.lib.optionalAttrs (builtins.hasAttr system releases) {
        cc-switch = prev.stdenvNoCC.mkDerivation {
          pname = "cc-switch";
          inherit version;
          src = prev.fetchurl {
            url = "https://github.com/farion1231/cc-switch/releases/download/v${version}/CC-Switch-v${version}-Linux-${release.arch}.deb";
            inherit (release) hash;
          };

          nativeBuildInputs = with prev; [ dpkg autoPatchelfHook wrapGAppsHook3 ];
          buildInputs = with prev; [
            stdenv.cc.cc.lib
            wayland
            xz
            openssl
            gtk3
            gdk-pixbuf
            cairo
            glib
            glib-networking
            webkitgtk_4_1
            libsoup_3
            librsvg
          ];

          # The tray implementation loads appindicator at runtime.
          runtimeDependencies = [ prev.libayatana-appindicator ];

          dontUnpack = true;
          installPhase = ''
            runHook preInstall
            dpkg-deb -x "$src" unpacked
            mkdir -p "$out"
            cp -r unpacked/usr/. "$out/"
            substituteInPlace "$out"/share/applications/*.desktop \
              --replace-fail "Exec=cc-switch" "Exec=$out/bin/cc-switch"
            runHook postInstall
          '';

          meta = {
            homepage = "https://github.com/farion1231/cc-switch";
            mainProgram = "cc-switch";
            platforms = builtins.attrNames releases;
          };
        };
      })
  ];
}
