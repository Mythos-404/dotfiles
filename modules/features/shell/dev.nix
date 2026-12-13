_: {
  flake.modules.homeManager.shell-dev = {pkgs, ...}: {
    home.packages = with pkgs; [
      tokei
      pgcli
      mongosh
      sqlite
    ];

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableZshIntegration = true;
      enableBashIntegration = true;
    };

    xdg.configFile = {
      "pip/pip.conf".text = ''
        [global]
        index-url = https://mirrors.ustc.edu.cn/pypi/simple
      '';

      "uv/uv.toml".text = ''
        [[index]]
        url = "https://mirrors.ustc.edu.cn/pypi/simple"
        default = true
      '';
    };
  };
}
