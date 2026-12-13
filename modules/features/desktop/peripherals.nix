_: {
  flake.modules.nixos.desktop-peripherals = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      pulseaudio # provides `pactl`
    ];

    security.rtkit.enable = true;

    hardware = {
      bluetooth.enable = true;
      i2c.enable = true;
    };

    services = {
      pulseaudio.enable = false;

      pipewire = {
        enable = true;
        alsa = {
          enable = true;
          support32Bit = true;
        };
        pulse.enable = true;
        wireplumber.enable = true;
      };

      blueman.enable = true;
      upower.enable = true;
      printing.enable = true;
      geoclue2.enable = true;

      keyd = {
        enable = true;
        keyboards.default.settings.main = {
          capslock = "overload(control, esc)";
          esc = "capslock";
        };
      };
    };
  };
}
