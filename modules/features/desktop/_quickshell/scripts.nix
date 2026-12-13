{pkgs}: {
  wallpaperSet = pkgs.writeShellApplication {
    name = "wallpaper-set";
    runtimeInputs = with pkgs; [
      awww
      matugen
      jq
      coreutils
      util-linux
    ];
    text = builtins.readFile ./scripts/wallpaper-set.sh;
  };

  clipboardAction = pkgs.writeShellApplication {
    name = "clipboard-action";
    runtimeInputs = with pkgs; [
      cliphist
      wl-clipboard
      coreutils
      file
    ];
    text = builtins.readFile ./scripts/clipboard-action.sh;
  };
}
