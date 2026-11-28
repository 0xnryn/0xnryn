{ ... }:
{
  flake.nixosModules.gpt-disko = { config, lib, pkgs, modulesPath, ... }:
  let
    btrfsOpts = [
      "compress=zstd:1" # Reduces bytes written to NAND while boosting NVMe throughput
      "noatime"         # Eliminates metadata writes every time a file is read
      "discard=async"   # Batches TRIM commands asynchronously without I/O stalls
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
          device = "/dev/disk/by-id/nvme-SAMSUNG_MZALQ512HBLU-00BL2_S65DNX2T624732";
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "1G";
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
                    allowDiscards = true;     # Passes Btrfs TRIM through to the SSD controller
                    bypassWorkqueues = true;  # Cuts dm-crypt latency and CPU overhead on NVMe
                  };
                  content = {
                    type = "btrfs";
                    extraArgs = [ "-f" "-L" "nixos" ];
                    subvolumes = {
                      "@root" = {
                        mountpoint = "/";
                        mountOptions = btrfsOpts;
                      };
                      "@home" = {
                        mountpoint = "/home";
                        mountOptions = btrfsOpts;
                      };
                      "@nix" = {
                        mountpoint = "/nix";
                        mountOptions = btrfsOpts;
                      };
                      "@persist" = {
                        mountpoint = "/persist";
                        mountOptions = btrfsOpts;
                      };
                      "@log" = {
                        mountpoint = "/var/log";
                        mountOptions = btrfsOpts;
                      };
                      "@swap" = {
                        mountpoint = "/swap";
                        mountOptions = [ "noatime" ];
                        swap.swapfile.size = "32G"; # Adjust to match your RAM if using hibernation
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

    # Required so early boot and logging work reliably across rollbacks
    fileSystems."/persist".neededForBoot = true;
    fileSystems."/var/log".neededForBoot = true;

    # Periodically verify Btrfs data/metadata checksums against silent bit-rot
    services.btrfs.autoScrub = {
      enable = true;
      interval = "monthly";
      fileSystems = [ "/" ];
    };

    # Deduplicate identical store files via hardlinks and prune old generations
    nix.settings.auto-optimise-store = true;
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };
}