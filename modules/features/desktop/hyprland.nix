{config, ...}: let
  inherit (config.meta) user mutableDesktopConfigs;
in {
  flake.modules = {
    nixos.desktop-hyprland = {
      lib,
      pkgs,
      ...
    }: {
      programs.hyprland.enable = true;

      xdg = {
        autostart.enable = lib.mkDefault true;
        menus.enable = lib.mkDefault true;
        mime.enable = lib.mkDefault true;
        icons.enable = lib.mkDefault true;

        terminal-exec = {
          enable = true;
          package = pkgs.xdg-terminal-exec;
          settings = let
            terminal = ["kitty.desktop"];
          in {
            hyprland = terminal;
            niri = terminal;
            default = terminal;
          };
        };

        portal = {
          enable = true;
          xdgOpenUsePortal = true;
          config = {
            common.default = ["gtk"];
            hyprland.default = ["hyprland" "gtk"];
          };
          extraPortals = with pkgs; [
            xdg-desktop-portal-gtk
            xdg-desktop-portal-hyprland
          ];
        };
      };
    };

    homeManager.desktop-hyprland = {
      config,
      pkgs,
      ...
    }: let
      volume-ctl = pkgs.writeShellApplication {
        name = "volume-ctl";
        runtimeInputs = with pkgs; [pamixer];
        text = ''
          # Quickshell Osd.qml natively tracks PipeWire sink/source volume & mute changes
          case "''${1:-}" in
            --inc)
              [[ "$(pamixer --get-mute)" == "true" ]] && pamixer -u
              pamixer -i "''${2:-5}" ;;
            --dec)
              [[ "$(pamixer --get-mute)" == "true" ]] && pamixer -u
              pamixer -d "''${2:-5}" ;;
            --toggle)      pamixer -t ;;
            --toggle-mic)  pamixer --default-source -t ;;
            *) echo "Usage: volume-ctl [--inc|--dec|--toggle|--toggle-mic] [step]" ;;
          esac
        '';
      };

      swap-workspace = pkgs.writeShellApplication {
        name = "swap-workspace";
        runtimeInputs = with pkgs; [hyprland];
        text = ''
          hyprctl eval "
          local target_id = ''${1:-0}
          if target_id < 1 then return end
          local cur = hl.get_active_workspace()
          local target = hl.get_workspace(tostring(target_id))
          local cur_wins = hl.get_workspace_windows(cur)
          local target_wins = target and hl.get_workspace_windows(target) or {}
          for _, w in ipairs(target_wins) do
            hl.dispatch(hl.dsp.window.move({ workspace = tostring(cur.id), window = w, follow = false }))
          end
          for _, w in ipairs(cur_wins) do
            hl.dispatch(hl.dsp.window.move({ workspace = tostring(target_id), window = w, follow = false }))
          end
          "
        '';
      };

      scratchpad-toggle = pkgs.writeShellApplication {
        name = "scratchpad-toggle";
        runtimeInputs = with pkgs; [hyprland jq];
        text = ''
          NAME="$1"; shift
          CLASS="$1"; shift
          CMD="$*"

          COUNT=$(hyprctl clients -j | jq -r --arg c "$CLASS" \
            '[.[] | select(.class == $c)] | length')

          if [[ "$COUNT" -eq 0 ]]; then
            hyprctl dispatch "hl.dsp.exec_cmd($(jq -Rn --arg c "$CMD" '$c'))"
          else
            hyprctl dispatch "hl.dsp.workspace.toggle_special($(jq -Rn --arg n "$NAME" '$n'))"
          fi
        '';
      };
    in {
      home.packages =
        [
          volume-ctl
          swap-workspace
          scratchpad-toggle
        ]
        ++ (with pkgs; [
          wl-clipboard
          cliphist
          brightnessctl
          pamixer
          alsa-utils
          libnotify
          hyprshot
          wf-recorder
          slurp
          grim
          swappy
          hyprpicker
          jq
          tesseract
        ]);

      home.sessionVariables = {
        FILE_MANAGER = "kitty -1 -e yazi";
        XDG_CURRENT_DESKTOP = "Hyprland";
        XDG_SESSION_DESKTOP = "Hyprland";
        XDG_SESSION_TYPE = "wayland";
        NIXOS_OZONE_WL = "1";
        MOZ_ENABLE_WAYLAND = "1";
        MOZ_WEBRENDER = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
        _JAVA_AWT_WM_NONREPARENTING = "1";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        QT_QPA_PLATFORM = "wayland";
        SDL_VIDEODRIVER = "wayland";
        GDK_BACKEND = "wayland";
      };

      xdg.configFile."hypr".source =
        if mutableDesktopConfigs
        then config.lib.file.mkOutOfStoreSymlink "${user.homeDirectory}/.dotfiles/modules/features/desktop/_hypr"
        else ./_hypr;

      systemd.user.targets.hyprland-session.Unit = {
        Description = "Hyprland compositor session";
        Documentation = ["man:systemd.special(7)"];
        BindsTo = ["graphical-session.target"];
        Wants = ["graphical-session-pre.target"];
        After = ["graphical-session-pre.target"];
      };
    };
  };
}
