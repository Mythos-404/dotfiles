{inputs, ...}: {
  flake-file.inputs.fzf-tab-source = {
    url = "github:Freed-Wu/fzf-tab-source";
    flake = false;
  };

  flake.modules = {
    nixos.shell-zsh = {
      programs.zsh.enable = true;
    };

    homeManager.shell-zsh = {
      config,
      lib,
      pkgs,
      ...
    }: let
      home = config.home.homeDirectory;
      extraPath = "${home}/.local/bin:${config.xdg.dataHome}/go/bin:${home}/.cargo/bin";
    in {
      home.shellAliases = {
        cat = "bat -p";
        ps = "procs";
        lzg = "lazygit";
        N = "nvim";
      };

      programs.zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";
        enableCompletion = true;
        autosuggestion.enable = true;
        historySubstringSearch.enable = true;
        sessionVariables.LESSOPEN = "|~/.lessfilter %s";

        plugins = with pkgs; [
          {
            name = "powerlevel10k";
            src = zsh-powerlevel10k;
            file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
          }
          {
            name = "fzf-tab";
            src = zsh-fzf-tab;
            file = "share/fzf-tab/fzf-tab.plugin.zsh";
          }
          {
            name = "fzf-tab-source";
            src = inputs.fzf-tab-source;
            file = "fzf-tab-source.plugin.zsh";
          }
          {
            name = "fast-syntax-highlighting";
            src = zsh-fast-syntax-highlighting;
            file = "share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh";
          }
        ];

        initContent = lib.mkMerge [
          (lib.mkOrder 500 ''
            if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
              source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
            fi
          '')
          (lib.mkOrder 1000 ''
            source ~/.p10k.zsh
            export PATH="$PATH:${extraPath}"

            zstyle ':completion:*' menu no
            zstyle ':completion:*' extra-verbose true
            zstyle ':completion:*:descriptions' format '[%d]'
            zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}
            zstyle ':fzf-tab:*' continuous-trigger 'alt-space'
            zstyle ':fzf-tab:*' switch-group 'alt-h' 'alt-l'
          '')
        ];
      };

      home.file = {
        ".p10k.zsh".source = ./_assets/p10k.zsh;

        ".lessfilter" = {
          executable = true;
          text = ''
            #!/usr/bin/env bash
            set -o pipefail

            path="$1"

            if [[ "$(file -Lbs --mime-type -- "$path" 2>/dev/null || true)" == image/* ]]; then
              if [[ -n "''${FZF_PREVIEW_COLUMNS:-}" && -n "''${FZF_PREVIEW_LINES:-}" ]]; then
                if ! ${pkgs.kitty}/bin/kitten icat \
                  --clear --transfer-mode=memory --unicode-placeholder --stdin=no \
                  --place="''${FZF_PREVIEW_COLUMNS}x''${FZF_PREVIEW_LINES}@0x0" \
                  "$path" | sed '$d' | sed $'$s/$/\e[m/'; then
                  file --brief -- "$path"
                fi
              else
                file --brief -- "$path"
              fi
              exit 0
            fi

            exec ${inputs.fzf-tab-source}/bin/lessfilter "$@"
          '';
        };
      };
    };
  };
}
