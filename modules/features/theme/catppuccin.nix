{
  config,
  inputs,
  ...
}: let
  inherit (config.meta.cliTheme) flavor accent;
in {
  flake-file.inputs.catppuccin = {
    url = "github:catppuccin/nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.homeManager.theme-catppuccin = {
    imports = [inputs.catppuccin.homeModules.catppuccin];

    catppuccin = {
      enable = true;
      autoEnable = true;
      inherit flavor accent;

      # System UI uses dynamic matugen colors; editors manage their own themes
      hyprland.enable = false;
      rofi.enable = false;
      nvim.enable = false;
      vscode.profiles.default.enable = false;
    };
  };
}
