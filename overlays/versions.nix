{
  nixpkgs-master,
  nixpkgs-unstable,
  niri,
}:

_final: prev:
let
  inherit (prev.stdenv.hostPlatform) system;
  load =
    source:
    import source {
      inherit system;
      config.allowUnfree = true;
    };
  sources = {
    master = load nixpkgs-master;
    unstable = load nixpkgs-unstable;
  };

  exceptions = {
    chatgpt = "unstable";
    codex = "unstable";
    antigravity-hub = "master";
    antigravity-ide = "master";
    antigravity-cli = "master";
  };
in
prev.lib.mapAttrs (name: channel: sources.${channel}.${name}) exceptions
// {
  niri = niri.packages.${system}.niri;
}
