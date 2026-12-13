{
  inputs,
  lib,
  ...
}: {
  imports = [
    inputs.flake-file.flakeModules.dendritic
    inputs.home-manager.flakeModules.home-manager
  ];

  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];

  flake-file = {
    description = "Mythos_404's Dendritic NixOS Configuration";

    formatter = pkgs: pkgs.alejandra;

    inputs = {
      nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
      nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

      home-manager = {
        url = "github:nix-community/home-manager";
        inputs.nixpkgs.follows = "nixpkgs";
      };

      flake-parts.inputs.nixpkgs-lib.follows = lib.mkForce "nixpkgs";
    };
  };
}
