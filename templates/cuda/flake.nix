{
  description = "cuda development environment";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      devShells.${system}.default =
        (pkgs.mkShell.override { stdenv = pkgs.cudaPackages.backendStdenv; })
          {
            packages = with pkgs; [
              cudaPackages.cuda_nvcc
              cudaPackages.cuda_cudart
              cudaPackages.libcublas
              cmake
              ninja
              python3
              uv
            ];
            CUDACXX = "${pkgs.cudaPackages.cuda_nvcc}/bin/nvcc";
            CMAKE_CUDA_COMPILER = "${pkgs.cudaPackages.cuda_nvcc}/bin/nvcc";
          };
    };
}
