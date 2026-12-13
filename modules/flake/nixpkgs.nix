{
  config,
  inputs,
  ...
}: let
  overlays = [
    config.flake.overlays.local
    inputs.nix-cachyos-kernel.overlays.pinned
    inputs.nix4vscode.overlays.default
    inputs.yazi.overlays.default
    (final: _prev: {
      # Lazy access to stable nixpkgs (`pkgs.stable.<pkg>`) without extra upfront eval
      stable = import inputs.nixpkgs-stable {
        inherit (final.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
    })
  ];
in {
  perSystem = {system, ...}: {
    _module.args.pkgs = import inputs.nixpkgs {
      inherit system overlays;
      config.allowUnfree = true;
    };
  };
}
