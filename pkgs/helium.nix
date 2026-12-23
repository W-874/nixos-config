{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  alsa-lib,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  gtk3,
  gtk4,
  libdrm,
  libgbm,
  libglvnd,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  pipewire,
  systemdLibs,
  vulkan-loader,
  wayland,
}:
stdenv.mkDerivation (final: {
  pname = "helium";
  version = "0.23.4.1";
  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${final.version}/helium-${final.version}-x86_64_linux.tar.xz";
    hash = "sha256-Bez6BMWjKXBGFWr8y3LDli0hCPpG2VZjmeA6dj0/0/o=";
  };
  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    glib
    libdrm
    libgbm
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
  ];
  runtimeDependencies = map lib.getLib [
    gtk3
    gtk4
    libglvnd
    pipewire
    systemdLibs
    vulkan-loader
    wayland
  ];
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/helium"
    install -Dm644 helium.desktop "$out/share/applications/helium.desktop"
    install -Dm644 product_logo_256.png "$out/share/icons/hicolor/256x256/apps/helium.png"
    rm -f chromedriver libqt{5,6}_shim.so
    cp -a . "$out/lib/helium/"
    makeWrapper "$out/lib/helium/helium" "$out/bin/helium" \
      --set CHROME_WRAPPER "$out/bin/helium" --set CHROME_DESKTOP helium.desktop \
      --add-flags "--ozone-platform-hint=auto"
    runHook postInstall
  '';
  meta = {
    description = "Helium web browser";
    homepage = "https://helium.computer/";
    platforms = [ "x86_64-linux" ];
    mainProgram = "helium";
  };
})
