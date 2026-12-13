_: {
  flake.modules.nixos.kmscon = {pkgs, ...}: {
    services.kmscon = {
      enable = true;
      fonts = with pkgs; [
        {
          name = "Maple Mono NF CN";
          package = maple-mono.NF-CN-unhinted;
        }
        {
          name = "Iosevka Term";
          package = nerd-fonts.iosevka-term;
        }
      ];
      extraOptions = "--term xterm-256color";
      extraConfig = "font-size=17";
      hwRender = true;
    };
  };
}
