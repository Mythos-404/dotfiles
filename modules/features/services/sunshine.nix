_: {
  flake.modules.nixos.sunshine = {
    services.sunshine = {
      enable = true;
      autoStart = true;
      capSysAdmin = true;
      openFirewall = true;
      settings = {
        origin_web_ui_allowed = "pc";
        lan_encryption_mode = 2;
        wan_encryption_mode = 2;
      };
    };
  };
}
