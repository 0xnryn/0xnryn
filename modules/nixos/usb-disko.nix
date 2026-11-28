{ ... }:
{
  flake.nixosModules.usb-disko = { config, lib, pkgs, modulesPath, target_disk, ... }:
  let
    usbBtrfsOpts = [
      "compress=zstd:3"
      "noatime"
      "space_cache=v2"
    ];
  in
  {
    imports = [
      (modulesPath + "/installer/scan/not-detected.nix")
    ];

    disko.devices = {
      disk = {
        main = {
          type = "disk";
          device = target_disk;
          content = {
            type = "gpt";
            partitions = {
              boot = {
                size = "1M";
                type = "EF02";
              };
              ESP = {
                size = "512M";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = [ "umask=0077" ];
                };
              };
              luks = {
                size = "100%";
                content = {
                  type = "luks";
                  name = "enc";
                  settings = {
                    allowDiscards = true;
                  };
                  content = {
                    type = "btrfs";
                    extraArgs = [ "-f" "-L" "nixos-usb" ];
                    subvolumes = {
                      "@nix" = {
                        mountpoint = "/nix";
                        mountOptions = usbBtrfsOpts;
                      };
                      "@persist" = {
                        mountpoint = "/persist";
                        mountOptions = usbBtrfsOpts;
                      };
                      "@home" = {
                        mountpoint = "/home";
                        mountOptions = usbBtrfsOpts;
                      };
                    };
                  };
                };
              };
            };
          };
        };
      };
    };

    # Ephemeral RAM root to eliminate OS temp/cache writes to the 32 GB USB stick
    fileSystems."/" = {
      device = "none";
      fsType = "tmpfs";
      options = [ "defaults" "size=2G" "mode=755" ];
    };

    fileSystems."/persist".neededForBoot = true;

    # Flash-wear & space management specific to the 32 GB USB drive
    zramSwap = {
      enable = true;
      memoryPercent = 50;
    };

    services.journald.extraConfig = ''
      Storage=volatile
      RuntimeMaxUse=64M
    '';

    nix.settings.auto-optimise-store = true;
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 3d";
    };
  };
}