{
  description = "hardware development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          openocd
          flashrom
          picocom
          sigrok-cli
          pulseview
          dtc
          gcc-arm-embedded
        ];
        CROSS_COMPILE = "arm-none-eabi-";
      };
    };
}
