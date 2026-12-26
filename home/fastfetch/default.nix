{ pkgs, ... }:

let
  python = pkgs.python3.withPackages (ps: [ ps.wcwidth ]);
  modules = "os:kernel:wm:terminal:shell:uptime:host:cpu:gpu:display:memory:disk:battery";
in
{
  programs.fish.functions.fastfetch = ''

    set -l layout normal
    if test (count $argv) -eq 2; and test "$argv[1]" = --config; and test "$argv[2]" = nerd
      set layout nerd
    else if test (count $argv) -gt 0; or not isatty stdout
      command fastfetch $argv
      return
    end

    command fastfetch --format json -s ${modules} | ${python}/bin/python3 ${./render.py} $layout ${./nixos-full.txt}
  '';
}
