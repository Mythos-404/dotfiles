_: {
  flake.modules = {
    nixos.desktop-fcitx5 = {pkgs, ...}: {
      i18n.inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5 = {
          waylandFrontend = true;
          addons = with pkgs; [
            qt6Packages.fcitx5-configtool
            fcitx5-gtk
            (fcitx5-rime.override {
              rimeDataPkgs = [pkgs.rime-ice];
            })
            librime
            librime-lua
          ];
        };
      };
    };

    homeManager.desktop-fcitx5 = {
      xdg.dataFile = {
        "fcitx5/rime/default.custom.yaml".source =
          ./_fcitx5/default.custom.yaml;
        "fcitx5/rime/double_pinyin_flypy.custom.yaml".source =
          ./_fcitx5/double_pinyin_flypy.custom.yaml;
      };
    };
  };
}
