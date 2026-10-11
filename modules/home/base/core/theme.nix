{inputs, ...}: {
  # https://github.com/catppuccin/nix
  imports = [
    inputs.catppuccin.homeModules.catppuccin
  ];

  catppuccin = {
    # The default `enable` value for all available programs.
    autoEnable = true;
    enable = true;
    # one of "latte", "frappe", "macchiato", "mocha"
    flavor = "mocha";
    # one of "blue", "flamingo", "green", "lavender", "maroon", "mauve", "peach", "pink", "red", "rosewater", "sapphire", "sky", "teal", "yellow"
    accent = "pink";

    vscode.profiles.default.enable = false;
    lazygit.enable = false;
    nvim.enable = false;
  };
}
