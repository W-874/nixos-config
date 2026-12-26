{
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  wayland,
  xz,
  openssl,
  gtk3,
  gdk-pixbuf,
  cairo,
  glib,
  glib-networking,
  webkitgtk_4_1,
  libsoup_3,
  librsvg,
  libayatana-appindicator,
}:

let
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
  release = releases.${stdenv.hostPlatform.system};
in
stdenvNoCC.mkDerivation (final: {
  pname = "cc-switch";
  version = "4.0.57";

  src = fetchurl {
    url = "https://github.com/farion1231/cc-switch/releases/download/v${final.version}/CC-Switch-v${final.version}-Linux-${release.arch}.deb";
    inherit (release) hash;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];
  buildInputs = [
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

  # The tray loads appindicator dynamically.
  runtimeDependencies = [ libayatana-appindicator ];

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
})
