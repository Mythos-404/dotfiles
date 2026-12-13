_: {
  flake.modules.homeManager.shell-bash = {config, ...}: let
    home = config.home.homeDirectory;
  in {
    programs.bash = {
      enable = true;
      enableCompletion = true;
      bashrcExtra = ''
        export PATH="$PATH:${home}/.local/bin:${config.xdg.dataHome}/go/bin:${home}/.cargo/bin"
      '';
    };
  };
}
