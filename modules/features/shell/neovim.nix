{inputs, ...}: {
  flake-file.inputs.nvimdots = {
    url = "github:Mythos-404/nvimdots";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.homeManager.shell-neovim = _: {
    imports = [inputs.nvimdots.homeManagerModules.default];

    programs.neovim = {
      nvimdots = {
        enable = true;
        withDefaultTools = true;
        withImagePreview = true;
      };

      # Load agenix-decrypted AI API keys strictly inside Neovim's process env
      # (works for both terminal nvim and GUI neovide without polluting shell env).
      extraWrapperArgs = [
        "--run"
        ''
          if [ -r /run/agenix/nvim-ai-keys ]; then
            set -a
            . /run/agenix/nvim-ai-keys
            set +a
          fi
        ''
      ];
    };
  };
}
