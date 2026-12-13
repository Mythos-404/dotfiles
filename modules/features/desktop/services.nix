_: {
  flake.modules = {
    nixos.desktop-services = {
      # Required system D-Bus backend for udiskie
      services.udisks2.enable = true;
    };

    homeManager.desktop-services = {
      services = {
        udiskie.enable = true;
        playerctld.enable = true;
      };
    };
  };
}
