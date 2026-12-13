{lib, ...}: {
  options.meta = lib.mkOption {
    type = lib.types.submodule {
      options = {
        stateVersion = lib.mkOption {
          type = lib.types.str;
          default = "25.05";
          description = "NixOS and Home Manager stateVersion.";
        };

        mutableDesktopConfigs = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Link desktop UI configs (_hypr, _quickshell) directly to ~/.dotfiles for instant hot-reload.";
        };

        user = {
          name = lib.mkOption {
            type = lib.types.str;
            description = "Primary system username.";
          };
          displayName = lib.mkOption {
            type = lib.types.str;
            description = "Display name for Git and user profile.";
          };
          email = lib.mkOption {
            type = lib.types.str;
            description = "Primary user email address.";
          };
          homeDirectory = lib.mkOption {
            type = lib.types.str;
            description = "Primary user home directory.";
          };
        };

        cliTheme = {
          flavor = lib.mkOption {
            type = lib.types.enum ["latte" "frappe" "macchiato" "mocha"];
            default = "mocha";
            description = "Catppuccin flavor for CLI applications.";
          };
          accent = lib.mkOption {
            type = lib.types.str;
            default = "pink";
            description = "Catppuccin accent color for CLI applications.";
          };
        };
      };
    };
    description = "Shared metadata across dendritic modules.";
  };

  config.meta = {
    stateVersion = "25.05";
    mutableDesktopConfigs = true;

    user = {
      name = "mythos_404";
      displayName = "Mythos_404";
      email = "mythos_404@outlook.com";
      homeDirectory = "/home/mythos_404";
    };

    cliTheme = {
      flavor = "mocha";
      accent = "pink";
    };
  };
}
