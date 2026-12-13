_: {
  flake-file.inputs.nix4vscode = {
    url = "github:nix-community/nix4vscode";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.homeManager.desktop-apps = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs = {
      firefox = {
        enable = true;
        configPath = "${config.xdg.configHome}/mozilla/firefox";
      };

      vscode = {
        enable = true;
        package = pkgs.vscode;
        profiles.default = {
          userSettings = import ./_vscode/settings {inherit lib;};
          extensions = import ./_vscode/extensions.nix {inherit pkgs;};
        };
      };

      obs-studio = {
        enable = pkgs.stdenv.hostPlatform.isLinux;
        plugins = with pkgs.obs-studio-plugins; [
          wlrobs
          droidcam-obs
          input-overlay
          obs-source-clone
          obs-source-record
          obs-livesplit-one
          looking-glass-obs
          obs-vintage-filter
          obs-command-source
          obs-backgroundremoval
          obs-pipewire-audio-capture
          obs-vaapi
          obs-3d-effect
        ];
      };
    };

    home.packages = with pkgs; [
      # Gaming & communication
      mangohud
      (prismlauncher.override {
        jdks = [zulu21 zulu];
      })
      teamspeak6-client
      ayugram-desktop

      # Audio / GPU diagnostics
      pwvucontrol
      playerctl
      pulsemixer
      vulkan-tools
      mesa-demos
      nvitop
    ];
  };
}
