_: {
  flake.modules.homeManager.desktop-wallpaper = {pkgs, ...}: let
    scripts = import ./_quickshell/scripts.nix {inherit pkgs;};
    wallpaper-random = pkgs.writeShellApplication {
      name = "wallpaper-random";
      runtimeInputs = [scripts.wallpaperSet pkgs.awww pkgs.findutils pkgs.coreutils];
      text = ''
        WALLPAPER_DIR="''${1:-''${QS_WALLPAPER_DIR:-''${XDG_PICTURES_DIR:-$HOME/pic}/wallpapers}}"

        # Wait up to 15s for awww-daemon to bind its Wayland outputs after session start
        for _ in $(seq 1 75); do
          if awww query >/dev/null 2>&1; then
            break
          fi
          sleep 0.2
        done

        if ! IFS= read -r -d "" image < <(
          find "$WALLPAPER_DIR" -type f \
            \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
            -print0 | shuf -z -n 1
        ); then
          echo "No wallpaper found in: $WALLPAPER_DIR" >&2
          exit 1
        fi
        exec wallpaper-set "$image"
      '';
    };
  in {
    home.packages = [
      pkgs.awww
      wallpaper-random
    ];

    systemd.user.services = {
      awww = {
        Unit = {
          Description = "awww wallpaper daemon";
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
        };
        Service = {
          ExecStart = "${pkgs.awww}/bin/awww-daemon";
          Restart = "on-failure";
        };
        Install.WantedBy = ["graphical-session.target"];
      };

      wallpaper-init = {
        Unit = {
          Description = "Set initial random wallpaper and matugen theme";
          PartOf = ["graphical-session.target"];
          After = ["awww.service"];
          Requires = ["awww.service"];
        };
        Service = {
          Type = "oneshot";
          ExecStart = "${wallpaper-random}/bin/wallpaper-random";
        };
        Install.WantedBy = ["graphical-session.target"];
      };
    };
  };
}
