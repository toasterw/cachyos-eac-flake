{
  description = "CachyOS EAC kernel, packages, and NixOS module";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = {
    self,
    nixpkgs,
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    packages = import ./pkgs pkgs;
  in {
    packages.${system} =
      packages
      // {
        default = packages.linux-cachyos-eac;
      };

    nixosModules = {
      cachyos-eac = ./modules;
      default = self.nixosModules.cachyos-eac;
    };
  };
}
