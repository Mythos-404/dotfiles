{
  config,
  inputs,
  withSystem,
  ...
}: let
  inherit (config.meta) user stateVersion;
in {
  # Isomorphic host builder: produces both nixosConfigurations.<host> and
  # homeConfigurations."<user>@<host>" from the exact same pkgs and homeModules.
  flake.lib.mkHost = {
    hostname,
    system,
    nixosModules ? [],
    homeModules ? [],
  }:
    withSystem system (
      {pkgs, ...}: let
        nixos = inputs.nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};

          modules =
            [
              inputs.agenix.nixosModules.default
              inputs.home-manager.nixosModules.home-manager
              {
                nixpkgs.pkgs = pkgs;
                networking.hostName = hostname;
                system.stateVersion = stateVersion;

                home-manager = {
                  useGlobalPkgs = true;
                  # Share the per-user home-manager Nix profile so `just switch` and
                  # sudo-less `just home` operate on the exact same profile without conflicts.
                  useUserPackages = false;
                  enableLegacyProfileManagement = true;
                  backupFileExtension = "hm-bak";
                  overwriteBackup = true;
                  extraSpecialArgs = {inherit inputs;};
                  users.${user.name}.imports = homeModules;
                };
              }
            ]
            ++ nixosModules;
        };

        home = inputs.home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit inputs;
            osConfig = nixos.config;
          };
          modules = homeModules;
        };
      in {
        inherit nixos home;
      }
    );
}
