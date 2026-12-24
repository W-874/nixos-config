{ pkgs }:
let
  inherit (pkgs) lib;
  appearance = pkgs.stdenv.mkDerivation {
    pname = "ses-thunar-appearance";
    version = "1";
    src = ./.;
    nativeBuildInputs = [ pkgs.pkg-config ];
    buildInputs = [ pkgs.gtk3 ];
    dontConfigure = true;
    buildPhase = ''
      runHook preBuild
      $CC -Wall -fPIC -shared -o ses-thunar.so theme.c \
        -DSES_SHARE="\"$out/share\"" $(pkg-config --cflags --libs gtk+-3.0)
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib" "$out/share/icons"
      cp ses-thunar.so "$out/lib/"
      cp -r icons "$out/share/icons/SES-Codicons"
      cp thunar.css LICENSE-Codicons README.md "$out/share/"
      runHook postInstall
    '';
  };
  # NixOS calls package.override { thunarPlugins = ...; }.
  makeThunar = { thunarPlugins ? [] }:
    let
      base = pkgs.thunar.override { inherit thunarPlugins; };
    in pkgs.symlinkJoin {
      name = "ses-thunar";
      paths = [ base ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm "$out/bin/thunar"
        makeWrapper "${base}/bin/thunar" "$out/bin/thunar" \
          --prefix GTK_MODULES : "${appearance}/lib/ses-thunar.so"
        # Keep D-Bus and the user service on the same entry point.
        for dir in lib/systemd/user share/dbus-1/services share/applications; do
          if [ -L "$out/$dir" ]; then
            rm "$out/$dir"
            mkdir -p "$out/$dir"
            cp -rs "${base}/$dir/." "$out/$dir/"
          fi
          for file in "$out/$dir"/*.service "$out/$dir"/*.desktop; do
            [ -f "$file" ] || continue
            rel="''${file#"$out/"}"
            if grep -Fq "${base}/bin/thunar" "$file"; then
              rm "$file"
              substitute "${base}/$rel" "$file" \
                --replace-fail "${base}/bin/thunar" "$out/bin/thunar"
            fi
          done
        done
      '';
      passthru = { inherit appearance; };
      meta = base.meta // { mainProgram = "thunar"; };
    };
in
lib.makeOverridable makeThunar {}
