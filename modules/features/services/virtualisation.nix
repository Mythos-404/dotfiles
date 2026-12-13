{config, ...}: let
  user = config.meta.user.name;
in {
  flake.modules.nixos.virtualisation = {pkgs, ...}: {
    boot.kernelModules = ["vfio-pci"];

    virtualisation = {
      docker.enable = false;

      podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
        autoPrune = {
          enable = true;
          dates = "weekly";
          flags = ["--all"];
        };
      };

      oci-containers.backend = "podman";

      libvirtd = {
        enable = true;
        qemu = {
          package = pkgs.qemu_kvm;
          runAsRoot = true;
        };
      };

      spiceUSBRedirection.enable = true;
    };

    environment.systemPackages = with pkgs; [
      virt-manager
      virt-viewer
      qemu_kvm
      qemu
    ];

    users.users.${user}.extraGroups = ["libvirt" "docker" "podman"];
  };
}
