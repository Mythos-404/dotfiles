{config, ...}: let
  nx = config.flake.modules.nixos;
  hm = config.flake.modules.homeManager;
in {
  flake.modules = {
    nixos.desktop.imports = [
      nx.base
      nx.desktop-fonts
      nx.desktop-peripherals
      nx.desktop-fcitx5
      nx.desktop-hyprland
      nx.desktop-services
    ];

    homeManager.desktop.imports = [
      hm.base
      hm.desktop-fcitx5
      hm.desktop-kitty
      hm.desktop-hyprland
      hm.desktop-quickshell
      hm.desktop-wallpaper
      hm.desktop-apps
      hm.desktop-services
    ];
  };
}
