{ nixpkgs-master, nixpkgs-unstable }:

_final: prev:
let
  load = source: import source {
    system = prev.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  sources = {
    master = load nixpkgs-master;
    unstable = load nixpkgs-unstable;
  };

  # Explicit exceptions only. Everything else stays on the shared stable base.
  exceptions = {
    master = [
      "chatgpt"
      "codex"
      "omp"
      "antigravity-hub"
      "antigravity-ide"
      "antigravity-cli"
    ];
    unstable = [ ];
  };
in
assert prev.lib.intersectLists exceptions.master exceptions.unstable == [ ];
prev.lib.genAttrs exceptions.master (name: sources.master.${name})
// prev.lib.genAttrs exceptions.unstable (name: sources.unstable.${name})
