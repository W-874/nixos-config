{
  description = "flutter development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      # Personal template. Review Android SDK terms before using on a new project.
      withSdk = true;
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          android_sdk.accept_license = withSdk;
        };
      };
      sdk =
        (pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "36" ];
          buildToolsVersions = [ "36.0.0" ];
          includeEmulator = false;
          includeNDK = false;
        }).androidsdk;
    in
    {
      devShells.${system}.default = pkgs.mkShell (
        {
          packages =
            (with pkgs; [
              jdk17
              gradle
              flutter
              clang
              cmake
              ninja
              pkg-config
              gtk3
              libepoxy
            ])
            ++ [ (if withSdk then sdk else pkgs.android-tools) ];
          JAVA_HOME = pkgs.jdk17.home;
        }
        // pkgs.lib.optionalAttrs withSdk {
          ANDROID_HOME = "${sdk}/libexec/android-sdk";
          ANDROID_SDK_ROOT = "${sdk}/libexec/android-sdk";
          GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdk}/libexec/android-sdk/build-tools/36.0.0/aapt2";
        }
      );
    };
}
