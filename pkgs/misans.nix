{
  lib,
  fetchurl,
  runCommandLocal,
  unzip,
}:

runCommandLocal "misans"
  {
    src = fetchurl {
      url = "https://hyperos.mi.com/font-download/MiSans.zip";
      hash = "sha256-tqofyCcDWSJhLfjt825WCbyhxUQeJc1XVyIEVpt7gdk=";
    };
    nativeBuildInputs = [ unzip ];
    meta.license = lib.licenses.unfree;
  }
  ''
    mkdir -p "$out/share/fonts/truetype"
    unzip -j "$src" 'MiSans/ttf/*.ttf' -d "$out/share/fonts/truetype"
  ''
