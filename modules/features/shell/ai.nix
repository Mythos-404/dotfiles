_: {
  flake.modules.homeManager.shell-ai = {pkgs, ...}: {
    home.packages = with pkgs; [
      # Coding agents
      codex
      antigravity-cli
      opencode

      # MCP servers
      mcp-nixos
      context7-mcp

      # Pipe-friendly AI CLI
      mods
    ];
  };
}
