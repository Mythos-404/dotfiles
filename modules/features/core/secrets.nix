_: {
  flake-file.inputs.agenix = {
    url = "github:ryantm/agenix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.core-secrets = {config, ...}: {
    age.secrets.nix-access-tokens = {
      file = ../../../secrets/nix-access-tokens.age;
      group = "wheel";
      mode = "0440";
    };

    nix.extraOptions = "!include ${config.age.secrets.nix-access-tokens.path}";
  };
}
