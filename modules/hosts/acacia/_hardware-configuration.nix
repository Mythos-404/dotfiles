{
  config,
  lib,
  modulesPath,
  ...
}: let
  btrfsUuid = "/dev/disk/by-uuid/f58bf9b6-e5e6-41ce-b23e-d3401602bd92";
in {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot = {
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "ahci"
        "thunderbolt"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];
      kernelModules = [];
    };
    kernelModules = ["kvm-amd"];
    extraModulePackages = [];
  };

  fileSystems = {
    "/" = {
      device = btrfsUuid;
      fsType = "btrfs";
      options = [
        "subvol=root"
        "compress=zstd"
      ];
    };

    "/home" = {
      device = btrfsUuid;
      fsType = "btrfs";
      options = [
        "subvol=home"
        "compress=zstd"
      ];
    };

    "/nix" = {
      device = btrfsUuid;
      fsType = "btrfs";
      options = [
        "subvol=nix"
        "noatime"
        "compress=zstd:5"
      ];
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/BAC7-3B93";
      fsType = "vfat";
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };

    "/swap" = {
      device = btrfsUuid;
      fsType = "btrfs";
      options = [
        "subvol=swap"
      ];
    };
  };

  swapDevices = [{device = "/swap/swapfile";}];

  networking.useDHCP = lib.mkDefault true;
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
