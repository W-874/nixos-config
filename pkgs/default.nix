final: prev: {
  # The final scope selects bootstrap XZ. Keep the original liblzma build.
  cc-switch = final.callPackage ./cc-switch.nix { inherit (prev) xz; };
  helium = final.callPackage ./helium.nix { };
  misans = final.callPackage ./misans.nix { };
  ses-thunar = final.callPackage ./ses-thunar { };

  # The UI must use the restricted NixOS wrapper instead of setting setuid.
  sparkle = prev.sparkle.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./sparkle-nixos.patch ];
  });

  # Remove when the pinned QQ no longer refers to Tencent's deleted amd64 build.
  qq =
    if prev.stdenv.hostPlatform.system == "x86_64-linux" && prev.qq.version == "3.2.34-2026-09-24" then
      final.callPackage ./qq.nix { inherit (prev) qq; }
    else
      prev.qq;
}
