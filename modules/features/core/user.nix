{config, ...}: let
  inherit (config.meta) user stateVersion;
  home = user.homeDirectory;

  browser = ["firefox.desktop"];
  editor = [
    "nvim.desktop"
    "code.desktop"
    "code-insiders.desktop"
  ];
in {
  flake.modules = {
    nixos.core-user = {pkgs, ...}: {
      users.users.${user.name} = {
        isNormalUser = true;
        description = user.displayName;
        extraGroups = ["wheel"];
        shell = pkgs.zsh;
      };
    };

    homeManager.core-user = {
      programs.home-manager.enable = true;

      home = {
        username = user.name;
        homeDirectory = home;
        inherit stateVersion;
        preferXdgDirectories = true;
      };

      xdg = {
        enable = true;
        cacheHome = "${home}/.cache";
        configHome = "${home}/.config";
        dataHome = "${home}/.local/share";
        stateHome = "${home}/.local/state";

        userDirs = {
          enable = true;
          createDirectories = true;
          setSessionVariables = true;

          desktop = "${home}/dkt";
          documents = "${home}/doc";
          download = "${home}/dls";
          projects = "${home}/pjs";
          music = "${home}/mus";
          pictures = "${home}/pic";
          publicShare = "${home}/psh";
          templates = "${home}/tpl";
          videos = "${home}/vid";

          extraConfig = {
            SCREENSHOTS = "${home}/pic/Screenshots";
          };
        };

        configFile."mimeapps.list".force = true;

        mimeApps = {
          enable = true;
          defaultApplications = {
            "application/json" = browser;
            "application/pdf" = browser;
            "application/xml" = browser;
            "application/xhtml+xml" = browser;
            "application/xhtml_xml" = browser;
            "application/rdf+xml" = browser;
            "application/rss+xml" = browser;
            "application/x-extension-htm" = browser;
            "application/x-extension-html" = browser;
            "application/x-extension-shtml" = browser;
            "application/x-extension-xht" = browser;
            "application/x-extension-xhtml" = browser;
            "application/x-wine-extension-ini" = editor;

            "text/html" = browser;
            "text/xml" = browser;
            "text/plain" = editor;

            "x-scheme-handler/about" = browser;
            "x-scheme-handler/ftp" = browser;
            "x-scheme-handler/http" = browser;
            "x-scheme-handler/https" = browser;
            "x-scheme-handler/vscode" = ["code-url-handler.desktop"];
            "x-scheme-handler/vscode-insiders" = ["code-insiders-url-handler.desktop"];
            "x-scheme-handler/zoommtg" = ["Zoom.desktop"];
            "x-scheme-handler/tg" = ["org.telegram.desktop.desktop"];

            "audio/*" = ["mpv.desktop"];
            "video/*" = ["mpv.desktop"];
            "image/*" = ["imv-dir.desktop"];
            "image/gif" = ["imv-dir.desktop"];
            "image/jpeg" = ["imv-dir.desktop"];
            "image/png" = ["imv-dir.desktop"];
            "image/webp" = ["imv-dir.desktop"];

            "inode/directory" = ["yazi.desktop"];
          };
        };
      };
    };
  };
}
