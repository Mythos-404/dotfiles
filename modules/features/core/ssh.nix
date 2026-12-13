_: {
  flake.modules.nixos.core-ssh = {
    services.openssh = {
      enable = true;
      settings = {
        X11Forwarding = true;
        PermitRootLogin = "prohibit-password";
        PasswordAuthentication = false;
      };
    };

    environment.enableAllTerminfo = false;
  };
}
