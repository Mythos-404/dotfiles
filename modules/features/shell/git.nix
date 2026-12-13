{config, ...}: let
  inherit (config.meta) user;
in {
  flake.modules.homeManager.shell-git = {
    config,
    lib,
    ...
  }: {
    # Ensure ~/.gitconfig does not shadow $XDG_CONFIG_HOME/git/config
    home.activation.removeExistingGitconfig = lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      rm -f ${config.home.homeDirectory}/.gitconfig
    '';

    programs = {
      gh = {
        enable = true;
        settings = {
          git_protocol = "ssh";
          prompt = "enabled";
          aliases = {
            co = "pr checkout";
            pv = "pr view";
          };
        };
      };

      git = {
        enable = true;
        lfs.enable = true;

        settings = {
          user = {
            inherit (user) email;
            name = user.displayName;
          };

          init.defaultBranch = "main";
          trim.bases = "develop,master,main";
          push.autoSetupRemote = true;
          pull.rebase = true;
          log.date = "iso";

          aliases = {
            br = "branch";
            co = "checkout";
            st = "status";
            ls = ''log --pretty=format:"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]" --decorate'';
            ll = ''log --pretty=format:"%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]" --decorate --numstat'';
            cm = "commit -m";
            ca = "commit -am";
            dc = "diff --cached";
            amend = "commit --amend -m";
            unstage = "reset HEAD --";
            merged = "branch --merged";
            unmerged = "branch --no-merged";
            nonexist = "remote prune origin --dry-run";
            delmerged = ''! git branch --merged | egrep -v "(^\*|main|master|dev|staging)" | xargs git branch -d'';
            delnonexist = "remote prune origin";
            update = "submodule update --init --recursive";
            foreach = "submodule foreach";
          };
        };
      };

      delta = {
        enable = true;
        enableGitIntegration = true;
        options = {
          diff-so-fancy = true;
          line-numbers = true;
          true-color = "always";
        };
      };

      lazygit = {
        enable = true;
        settings = {
          notARepository = "skip";
          os.editPreset = "nvim";
          git = {
            branchLogCmd = "git log --graph --color=always --abbrev-commit --decorate --date=relative --pretty=medium --oneline {{branchName}} --";
            diffRenderers = [
              {
                command = "delta --dark --pager=never --width=80";
              }
            ];
            parseEmoji = true;
          };
          gui = {
            nerdFontsVersion = "3";
            showBottomLine = false;
            border = "rounded";
            mouseEvents = false;
          };
        };
      };
    };
  };
}
