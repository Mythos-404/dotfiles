{inputs, ...}: {
  imports = [inputs.nvimdots.homeManagerModules.default];

  programs.neovim.nvimdots = {
    enable = true;

    # NixOS requires build tools/libraries to compile treesitter parsers and
    # build mason plugins/parsers.
    setBuildEnv = true;
    withBuildTools = true;

    # The config loads `haskell-tools.nvim` unconditionally, but only errors
    # when opening Haskell files if no toolchain is present.
    withHaskell = false;

    # lazy-lock.json stays writable under $XDG_CONFIG_HOME/nvim so `:Lazy update`
    # keeps working. Enable `bindLazyLock`/`mergeLazyLock` for Nix-managed pinning.
  };
}
