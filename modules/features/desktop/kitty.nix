_: {
  flake.modules.homeManager.desktop-kitty = {
    home.sessionVariables.TERMINAL = "kitty -1";

    programs.kitty = {
      enable = true;
      font = {
        name = "Maple Mono NF CN";
        size = 13;
      };

      settings = {
        shell_integration = "enabled";
        macos_option_as_alt = true;
        enable_audio_bell = false;
      };

      darwinLaunchOptions = ["--start-as=maximized"];
    };
  };
}
