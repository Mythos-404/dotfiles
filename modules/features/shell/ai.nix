_: {
  flake.modules.homeManager.shell-ai = {
    config,
    lib,
    pkgs,
    ...
  }: let
    # Read API key at runtime from agenix tmpfs without exposing secrets to /nix/store or shell env
    readAiKey = var:
      toString (pkgs.writeShellScript "mods-key-${var}" ''
        set -a
        . /run/agenix/nvim-ai-keys
        printf '%s' "''${${var}:-}"
      '');
  in {
    home.packages = with pkgs; [
      antigravity-cli
    ];

    # Reuse the unified MCP config for Antigravity CLI (~/.gemini/config/mcp_config.json)
    home.file.".gemini/config/mcp_config.json" = {
      source = config.xdg.configFile."mcp/mcp.json".source;
      force = true;
    };

    programs = {
      # Single source of truth for MCP servers across Codex, OpenCode, and Antigravity CLI
      mcp = {
        enable = true;
        servers = {
          nixos.command = lib.getExe pkgs.mcp-nixos;
          context7.command = lib.getExe pkgs.context7-mcp;
        };
      };

      codex = {
        enable = true;
        mutableSettings = true;
        enableMcpIntegration = true;
      };

      opencode = {
        enable = true;
        mutableSettings = true;
        enableMcpIntegration = true;
      };

      # Pipe-friendly AI CLI
      mods = {
        enable = true;
        enableZshIntegration = true;
        enableBashIntegration = true;
        settings = {
          default-api = "deepseek";
          default-model = "deepseek-flash";
          format = true;
          status-text = "Thinking";
          max-retries = 5;
          # Disable client-side sampling overrides (-1) so omitted YAML keys don't
          # default to Go's zero value (top_p = 0, rejected by DeepSeek)
          temp = -1.0;
          topp = -1.0;
          topk = -1;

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
  };
}
