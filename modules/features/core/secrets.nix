{config, ...}: let
  username = config.meta.user.name;
  nvimAiKeysFile = ../../../secrets/nvim-ai-keys.age;
in {
  flake-file.inputs.agenix = {
    url = "github:ryantm/agenix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.core-secrets = {
    config,
    lib,
    ...
  }: {
    age.secrets =
      {
        nix-access-tokens = {
          file = ../../../secrets/nix-access-tokens.age;
          group = "wheel";
          mode = "0440";
        };
      }
      // lib.optionalAttrs (builtins.pathExists nvimAiKeysFile) {
        nvim-ai-keys = {
          file = nvimAiKeysFile;
          owner = username;
          mode = "0400";
        };
      };

    nix.extraOptions = "!include ${config.age.secrets.nix-access-tokens.path}";
  };
}
