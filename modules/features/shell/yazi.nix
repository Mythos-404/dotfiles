{inputs, ...}: let
  duckdbFormats = ["csv" "tsv" "json" "parquet" "xlsx"];
  mkDuckdbPreviewer = ext: {
    url = "*.${ext}";
    run = "duckdb";
  };
  mkDuckdbPreloader = ext: {
    url = "*.${ext}";
    run = "duckdb";
    multi = false;
  };
in {
  flake-file.inputs = {
    # Keep upstream nixpkgs pin to hit yazi.cachix.org binary cache
    yazi.url = "github:sxyazi/yazi";

    yazi-plugins = {
      url = "github:yazi-rs/plugins";
      flake = false;
    };

    yazi-duckdb = {
      url = "github:wylie102/duckdb.yazi";
      flake = false;
    };
  };

  flake.modules.homeManager.shell-yazi = {pkgs, ...}: let
    yaziPlugins = inputs.yazi-plugins;
  in {
    programs.yazi = {
      enable = true;
      enableBashIntegration = true;
      enableZshIntegration = true;
      shellWrapperName = "Y";

      package = pkgs.yazi.override {
        _7zz = pkgs._7zz-rar;
        runtimeDeps = ps:
          (with pkgs; [
            ripdrag
            util-linux
            duckdb
            hexyl
          ])
          ++ ps;
      };

      settings = {
        mgr = {
          sort_by = "natural";
          sort_sensitive = true;
          sort_dir_first = true;
          show_symlink = true;
          mouse_events = ["click" "scroll" "touch" "drag"];
        };

        preview = {
          max_width = 2160;
          max_height = 3840;
          image_filter = "lanczos3";
          image_quality = 90;
        };

        opener.edit = [
          {
            run = ''''${EDITOR:=nvim} "$@"'';
            desc = "$EDITOR";
            block = true;
            for = "unix";
          }
        ];

        plugin = {
          prepend_previewers = map mkDuckdbPreviewer (duckdbFormats ++ ["db" "duckdb"]);
          append_previewers = [
            {
              url = "*";
              run = ''piper -- hexyl --border=none --terminal-width=$w "$1"'';
            }
          ];
          prepend_preloaders = map mkDuckdbPreloader duckdbFormats;
        };
      };

      keymap.mgr.prepend_keymap = [
        {
          on = "k";
          run = "arrow -1";
          desc = "Previous file";
        }
        {
          on = "j";
          run = "arrow 1";
          desc = "Next file";
        }
        {
          on = "z";
          run = "plugin zoxide";
          desc = "Jump to a directory via zoxide";
        }
        {
          on = "Z";
          run = "plugin fzf";
          desc = "Jump to a file/directory via fzf";
        }
        {
          on = ["g" "t"];
          run = "cd /tmp";
          desc = "Go to the temp directory";
        }
        {
          on = ["g" "r"];
          run = "cd /run/user";
          desc = "Go to the user run directory";
        }
        {
          on = ["g" "."];
          run = ["cd ~/.dotfiles" "hidden toggle"];
          desc = "Go to the dotfiles directory";
        }
        {
          on = "T";
          run = "plugin toggle-pane max-preview";
          desc = "Maximize or restore the preview pane";
        }
        {
          on = ["c" "m"];
          run = "plugin chmod";
          desc = "Chmod on selected files";
        }
        {
          on = ["M"];
          run = "plugin mount";
          desc = "Open mount menu";
        }
        {
          on = "f";
          run = "plugin jump-to-char";
          desc = "Jump to a character in the filename";
        }
        {
          on = ["<C-d>"];
          run = "plugin diff";
          desc = "Diff the selected with the hovered file";
        }
        {
          on = "H";
          run = "plugin duckdb -1";
          desc = "Scroll one column to the left";
        }
        {
          on = "L";
          run = "plugin duckdb +1";
          desc = "Scroll one column to the right";
        }
        {
          on = ["b" "o"];
          run = "plugin duckdb -open";
          desc = "Open with duckdb";
        }
        {
          on = ["b" "u"];
          run = "plugin duckdb -ui";
          desc = "Open with duckdb ui";
        }
      ];

      plugins = {
        git = "${yaziPlugins}/git.yazi";
        diff = "${yaziPlugins}/diff.yazi";
        mount = "${yaziPlugins}/mount.yazi";
        chmod = "${yaziPlugins}/chmod.yazi";
        piper = "${yaziPlugins}/piper.yazi";
        smart-enter = "${yaziPlugins}/smart-enter.yazi";
        full-border = "${yaziPlugins}/full-border.yazi";
        toggle-pane = "${yaziPlugins}/toggle-pane.yazi";
        jump-to-char = "${yaziPlugins}/jump-to-char.yazi";
        duckdb = inputs.yazi-duckdb;
      };

      initLua = ''
        require("git"):setup()
        require("full-border"):setup()
        require("duckdb"):setup()
      '';
    };
  };
}
