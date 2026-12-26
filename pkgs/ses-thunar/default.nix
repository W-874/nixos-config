{
  stdenv,
  gtk3,
  pkg-config,
  thunar,
  thunarPlugins ? [ ],
  symlinkJoin,
  makeWrapper,
}:

let
  base = thunar.override { inherit thunarPlugins; };
  appearance = stdenv.mkDerivation {
    pname = "ses-thunar-appearance";
    version = "1";
    src = ./.;
    nativeBuildInputs = [ pkg-config ];
    buildInputs = [ gtk3 ];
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
in
symlinkJoin {
  name = "ses-thunar";
  paths = [ base ];
  nativeBuildInputs = [ makeWrapper ];
  postBuild = ''
    cd "$out"
    rm bin/thunar
    makeWrapper "${base}/bin/thunar" "$out/bin/thunar" \
      --prefix GTK_MODULES : "${appearance}/lib/ses-thunar.so"

    # Services use Thunar, a relative symlink to the lowercase executable.
    for file in lib/systemd/user/thunar.service share/dbus-1/services/org.xfce.*.service; do
      rm "$file"
      substitute "${base}/$file" "$file" --replace-fail "${base}/bin/" "$out/bin/"
    done

    # Upstream links lib/systemd/user to share/systemd/user only without plugins.
    if [ ! -L lib/systemd/user ]; then
      ln -sf "$out/lib/systemd/user/thunar.service" share/systemd/user/thunar.service
    fi

    for file in share/applications/thunar{,-bulk-rename}.desktop; do
      rm "$file"
      substitute "${base}/$file" "$file" --replace-fail "Exec=thunar " "Exec=$out/bin/thunar "
    done
  '';
  passthru = { inherit appearance; };
  meta = base.meta // {
    mainProgram = "thunar";
  };
}
