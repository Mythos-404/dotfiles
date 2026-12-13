{config, ...}: let
  nx = config.flake.modules.nixos;
  hm = config.flake.modules.homeManager;
in {
  flake.modules = {
    nixos.base.imports = [
      nx.core-nix
      nx.core-secrets
      nx.core-locale
      nx.core-ssh
      nx.core-zram
      nx.core-packages
      nx.core-user
      nx.shell-zsh
    ];

    homeManager.base.imports = [
      hm.theme-catppuccin
      hm.core-user
      hm.core-packages
      hm.shell-ai
      hm.shell-zsh
      hm.shell-bash
      hm.shell-git
      hm.shell-dev
      hm.shell-neovim
      hm.shell-yazi
    ];
  };
}
