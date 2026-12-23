{config, ...}: let
  inherit (config.meta) user mutableDesktopConfigs;
in {
  flake.modules.homeManager.desktop-quickshell = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.programs.quickshellServices;
    inherit (pkgs) quickshell;
    scripts = import ./_quickshell/scripts.nix {inherit pkgs;};
    boolFlag = cond:
      if cond
      then "1"
      else "0";

    variables = {
      QS_WALLPAPER_SET = lib.getExe scripts.wallpaperSet;
      QS_CLIPBOARD_ACTION = lib.getExe scripts.clipboardAction;
      QS_CLIPHIST = lib.getExe pkgs.cliphist;
      QS_BRIGHTNESSCTL = lib.getExe pkgs.brightnessctl;
      QS_DDCUTIL = lib.getExe pkgs.ddcutil;
      QS_QALC = "${pkgs.libqalculate}/bin/qalc";
      QS_FIND = "${pkgs.findutils}/bin/find";
      QS_HYPRCTL = "${pkgs.hyprland}/bin/hyprctl";
      QS_SYSTEMCTL = "${pkgs.systemd}/bin/systemctl";
      QS_CURL = "${pkgs.curl}/bin/curl";
      QS_BASH = "${pkgs.bash}/bin/bash";
      QS_PINYIN_DICT = "${pkgs.rime-ice}/share/rime-data/cn_dicts/8105.dict.yaml";
      QS_WALLPAPER_DIR = cfg.wallpaperDirectory;
      QS_NOTIFICATION_HOST = boolFlag cfg.notifications.enable;
      QS_TRAY_HOST = boolFlag cfg.tray.enable;
      QS_WEATHER_ENABLED = boolFlag cfg.weather.enable;
      QS_WEATHER_LOCATION_FILE = cfg.weather.locationFile;
      QS_UPDATES_ENABLED = boolFlag cfg.updates.enable;
      QS_UPDATE_COMMAND = cfg.updates.command;
    };

    quote = value: let
      escaped = lib.replaceStrings ["\\" "\"" "\n" "%"] ["\\\\" "\\\"" "\\n" "%%"] value;
    in "\"${escaped}\"";
  in {
    options.programs.quickshellServices = {
      enable = lib.mkEnableOption "Quickshell desktop services" // {default = true;};
      wallpaperDirectory = lib.mkOption {
        type = lib.types.str;
        default = "${config.home.homeDirectory}/pic/wallpapers";
        description = "Directory searched recursively for local wallpapers.";
      };
      notifications.enable = lib.mkEnableOption "the notification host" // {default = true;};
      tray.enable = lib.mkEnableOption "the system tray host" // {default = true;};
      weather = {
        enable = lib.mkEnableOption "the weather service" // {default = true;};
        locationFile = lib.mkOption {
          type = lib.types.str;
          default = "/run/agenix/weather-location";
          description = "Runtime secret file containing the weather location (never stored in Nix store).";
        };
      };
      updates = {
        enable = lib.mkEnableOption "the update check service";
        command = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Shell command that prints the number of pending updates.";
        };
      };
    };

    config = lib.mkIf cfg.enable {
      home.packages = [
        quickshell
        scripts.wallpaperSet
        scripts.clipboardAction
        pkgs.matugen
        pkgs.libqalculate
        pkgs.ddcutil
        pkgs.curl
      ];

      home.sessionVariables = variables;

      xdg.configFile."quickshell".source =
        if mutableDesktopConfigs
        then config.lib.file.mkOutOfStoreSymlink "${user.homeDirectory}/.dotfiles/modules/features/desktop/_quickshell/config"
        else ./_quickshell/config;

      systemd.user.services.quickshell = {
        Unit =
          {
            Description = "Quickshell desktop services";
            PartOf = ["graphical-session.target"];
            After = ["graphical-session.target"];
          }
          // lib.optionalAttrs (!mutableDesktopConfigs) {
            X-Restart-Triggers = ["${./_quickshell/config}"];
          };

        Service = {
          ExecStart = "${lib.getExe quickshell} --no-duplicate --path ${config.xdg.configHome}/quickshell";
          Environment = lib.mapAttrsToList (name: value: "${name}=${quote value}") variables;
          Restart = "on-failure";
          RestartSec = 3;
        };

        Install.WantedBy = ["graphical-session.target"];
      };
    };
  };
}
