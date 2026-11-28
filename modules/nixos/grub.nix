{ ... }:
{
  flake.nixosModules.grub = { config, lib, pkgs, target_disk, ... }:
  {
    boot = {
      kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
      kernelModules = [ "kvm-amd" "kvm-intel" ];

      loader = {
        systemd-boot.enable = lib.mkForce false;
        efi.canTouchEfiVariables = lib.mkDefault false;

        grub = {
          enable = true;
          device = target_disk;
          efiSupport = lib.mkDefault true;
          efiInstallAsRemovable = lib.mkDefault true;
        };
      };

      initrd = {
        availableKernelModules = [
          "nvme"
          "ahci"
          "sd_mod"
          "uas"
          "usb_storage"
          "xhci_pci"
          "ehci_pci"
          "ohci_pci"
          "uhci_hcd"
          "usbhid"
          "hid_generic"
        ];
      };
    };
  };
}