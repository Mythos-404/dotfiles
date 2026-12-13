{inputs, ...}: {
  flake-file.inputs = {
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks-nix = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  imports = [
    inputs.treefmt-nix.flakeModule
    inputs.git-hooks-nix.flakeModule
  ];

  perSystem = {
    lib,
    pkgs,
    config,
    ...
  }: {
    pre-commit = {
      inherit pkgs;
      settings.hooks = {
        alejandra.enable = true;
        deadnix.enable = true;
        statix.enable = true;
        just = {
          enable = true;
          name = "just";
          description = "Format just files";
          files = "Justfile";
          entry = "bash -c 'for f in \"$@\"; do ${lib.getExe pkgs.just} --fmt --unstable --justfile \"$f\"; done'";
        };
        markdownlint.enable = true;
        shfmt = {
          enable = true;
          files = "\\.sh$";
          settings = {
            language-dialect = "bash";
            indent = 2;
            case-indent = true;
            space-redirects = true;
            simplify = false;
          };
        };
        ripsecrets.enable = true;
        trim-trailing-whitespace.enable = true;
      };
    };

    treefmt = {
      projectRootFile = "flake.lock";

      programs = {
        alejandra.enable = true;
        deadnix.enable = true;
        statix.enable = true;
        just.enable = true;
        mdformat.enable = true;
        shfmt = {
          enable = true;
          indent_size = 2;
          simplify = false;
        };
      };

      settings.formatter = {
        just.includes = ["Justfile"];
        shfmt = {
          includes = lib.mkForce ["*.sh"];
          options = ["-ln" "bash" "-ci" "-sr"];
        };
      };

      settings.global.excludes = [".envrc" "LICENSE"];
    };

    devShells.default = pkgs.mkShell {
      name = "dotfiles";

      packages = with pkgs; [
        bashInteractive
        nh
        just
        alejandra
        deadnix
        statix
        treefmt
        nixd
        shfmt
        shellcheck
        bash-language-server
        inputs.home-manager.packages.${pkgs.stdenv.hostPlatform.system}.default
        inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      shellHook = ''
        ${config.pre-commit.shellHook}
      '';
    };
  };
}
