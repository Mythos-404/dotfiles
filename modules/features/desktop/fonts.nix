_: {
  flake.modules.nixos.desktop-fonts = {pkgs, ...}: {
    fonts = {
      enableDefaultPackages = false;
      fontDir.enable = true;

      packages = with pkgs; [
        # Icon & Nerd fonts
        material-design-icons
        material-symbols
        font-awesome
        nerd-fonts.symbols-only
        nerd-fonts.iosevka
        nerd-fonts.iosevka-term
        nerd-fonts.jetbrains-mono

        # Latin, CJK & Emoji
        noto-fonts
        noto-fonts-color-emoji
        source-sans
        source-serif
        source-han-sans
        source-han-serif
        source-han-mono
        lxgw-wenkai-screen
        maple-mono.NF-CN-unhinted
      ];

      fontconfig = {
        antialias = true;
        hinting.enable = false;
        subpixel.rgba = "rgb";

        defaultFonts = {
          serif = [
            "Source Serif 4"
            "Source Han Serif SC"
            "Source Han Serif TC"
          ];
          sansSerif = [
            "Source Sans 3"
            "LXGW WenKai Screen"
            "Source Han Sans SC"
            "Source Han Sans TC"
          ];
          monospace = [
            "Maple Mono NF CN"
            "Source Han Mono SC"
            "Source Han Mono TC"
            "JetBrainsMono Nerd Font"
          ];
          emoji = ["Noto Color Emoji"];
        };
      };
    };
  };
}
