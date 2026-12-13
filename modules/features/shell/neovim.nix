{inputs, ...}: {
  flake-file.inputs.nvimdots = {
    url = "github:Mythos-404/nvimdots";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.homeManager.shell-neovim = _: {
    imports = [inputs.nvimdots.homeManagerModules.default];

    programs.neovim.nvimdots = {
      enable = true;
      withDefaultTools = true;
      withImagePreview = true;
    };
  };
}
