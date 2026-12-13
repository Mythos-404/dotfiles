_: {
  flake.modules.homeManager.shell-dev = {
    config,
    pkgs,
    ...
  }: {
    home.packages = with pkgs; [
      tokei
      sqlite
    ];

    # Keep Go artifacts out of $HOME root (XDG-compliant)
    home.sessionVariables = {
      GOPATH = "${config.xdg.dataHome}/go";
      GOBIN = "${config.xdg.dataHome}/go/bin";
      GOMODCACHE = "${config.xdg.cacheHome}/go/mod";
      GOCACHE = "${config.xdg.cacheHome}/go/build";
    };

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
