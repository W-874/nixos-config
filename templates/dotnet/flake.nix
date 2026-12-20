{
  description = "dotnet development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [ dotnet-sdk_10 ];
        DOTNET_ROOT = "${pkgs.dotnet-sdk_10}/share/dotnet";
      };
    };
}
