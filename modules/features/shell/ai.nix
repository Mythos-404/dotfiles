_: {
  flake.modules.homeManager.shell-ai = {pkgs, ...}: let
    # Read API key at runtime from agenix tmpfs without exposing secrets to /nix/store or shell env
    readAiKey = var:
      toString (pkgs.writeShellScript "mods-key-${var}" ''
        set -a
        . /run/agenix/nvim-ai-keys
        printf '%s' "''${${var}:-}"
      '');
  in {
    home.packages = with pkgs; [
      # Coding agents
      codex
      antigravity-cli
      opencode

      # MCP servers
      mcp-nixos
      context7-mcp
    ];

    # Pipe-friendly AI CLI
    programs.mods = {
      enable = true;
      enableZshIntegration = true;
      enableBashIntegration = true;
      settings = {
        default-api = "deepseek";
        default-model = "deepseek-flash";
        format = true;
        status-text = "Thinking";

        apis.deepseek = {
          base-url = "https://api.deepseek.com/v1";
          api-key-cmd = readAiKey "NVIM_DEEPSEEK_API_KEY";
          models = {
            deepseek-flash = {
              aliases = ["ds" "flash"];
              max-input-chars = 1000000;
            };
            deepseek-v4-pro = {
              aliases = ["pro" "ds-pro"];
              max-input-chars = 1000000;
            };
          };
        };
      };
    };
  };
}
