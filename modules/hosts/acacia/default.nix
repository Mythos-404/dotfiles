{config, ...}: let
  m = config.flake.modules;
  user = config.meta.user.name;

  acacia = config.flake.lib.mkHost {
    hostname = "acacia";
    system = "x86_64-linux";
    nixosModules = [
      ./_hardware-configuration.nix
      ./_boot.nix
      ./_nvidia.nix
      m.nixos.desktop
      m.nixos.virtualisation
    ];
    homeModules = [
      m.homeManager.desktop
    ];
  };
in {
  # Keep upstream nixpkgs pin to hit cache.lantian.pub binary cache
  flake-file.inputs.nix-cachyos-kernel = {
    url = "github:xddxdd/nix-cachyos-kernel/release";
    inputs.flake-parts.follows = "flake-parts";
  };

  flake = {
    nixosConfigurations.acacia = acacia.nixos;
    homeConfigurations."${user}@acacia" = acacia.home;
  };
}
