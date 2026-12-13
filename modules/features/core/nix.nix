{config, ...}: let
  inherit (config.meta.user) homeDirectory;
in {
  flake.modules.nixos.core-nix = {
    nix = {
      channel.enable = false;

      settings = {
        auto-optimise-store = true;
        builders-use-substitutes = true;
        trusted-users = ["@wheel" "root"];
        experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];

        substituters = [
          "https://nix-community.cachix.org"
          "https://mythos-404.cachix.org"
          "https://yazi.cachix.org"
          "https://cache.lantian.pub/lantian"
        ];

        trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "mythos-404.cachix.org-1:36HDeOT4aBoHWP/rtV2aY+m887BTKwKvygGBW9K13us="
          "yazi.cachix.org-1:Dcdz63NZKfvUCbDGngQDAZq6kOroIrFoyO064uvLh8k="
          "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        ];
      };
    };

    # nh replaces manual nixos-rebuild & nix-collect-garbage workflows
    programs.nh = {
      enable = true;
      flake = "${homeDirectory}/.dotfiles";
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = "--keep-since 7d --keep 5";
      };
    };
  };
}
