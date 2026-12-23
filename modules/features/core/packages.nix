_: {
  flake.modules = {
    nixos.core-packages = {pkgs, ...}: {
      # Keep root/system EDITOR clean for safety
      environment.variables.EDITOR = "nvim --clean";

      environment.systemPackages = with pkgs; [
        # Core tools
        zsh
        bash
        fastfetch
        neovim
        gnumake
        just
        git
        git-lfs

        # System inspection & monitoring
        procs
        strace
        ltrace
        lsof
        psmisc
        pciutils
        usbutils

        # Archives
        zip
        xz
        zstd
        unzipNLS
        p7zip

        # Text & structured data processing
        gnugrep
        gawk
        gnutar
        gnused
        sad
        jq
        yq-go
        jc
        fzf
        fd
        findutils
        (ripgrep.override {withPCRE2 = true;})

        # Disk usage
        duf
        dust
        gdu

        # Networking
        mtr
        gping
        dnsutils
        ldns
        doggo
        wget
        curl
        xh
        aria2
        socat
        nmap
        ipcalc
        iperf3
        tcpdump

        # Transfer & security & misc
        rsync
        croc
        libargon2
        openssl
        file
        which
        tree
        hyperfine
      ];
    };

    homeManager.core-packages = {pkgs, ...}: {
      home.packages = with pkgs; [
        xdg-utils
        xdg-user-dirs

        # Nix ecosystem tools
        nix-output-monitor
        nvd
        hydra-check
        nix-index
        nix-init
        nix-melt
        nix-tree

        # Misc
        gnupg
        ast-grep
      ];

      programs = {
        eza = {
          enable = true;
          git = true;
          icons = "auto";
          colors = "auto";
          extraOptions = ["--group-directories-first"];
        };

        bat = {
          enable = true;
          config.pager = "less -FR";
          extraPackages = with pkgs.bat-extras; [
            batdiff
            batgrep
            batwatch
          ];
        };

        btop = {
          enable = true;
          settings.theme_background = false;
        };

        # Ctrl-R is owned by Atuin
        fzf = {
          enable = true;
          historyWidget.command = "";
        };

        tealdeer = {
          enable = true;
          enableAutoUpdates = true;
          settings = {
            display = {
              compact = false;
              use_pager = true;
            };
            updates = {
              auto_update = false;
              auto_update_interval_hours = 720;
            };
          };
        };

        zoxide = {
          enable = true;
          enableBashIntegration = true;
          enableZshIntegration = true;
        };

        atuin = {
          enable = true;
          enableBashIntegration = true;
          enableZshIntegration = true;
          flags = ["--disable-up-arrow"];
          settings = {
            enter_accept = true;
            style = "compact";
            inline_height = 15;
            invert = true;
            show_help = false;
            show_tabs = false;
          };
        };
      };
    };
  };
}
