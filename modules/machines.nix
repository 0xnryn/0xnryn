{ inputs, lib, ... }:
let
  NixosMods = [
    inputs.home-manager.nixosModules.home-manager
    inputs.sops-nix.nixosModules.sops
    inputs.lanzaboote.nixosModules.lanzaboote
    inputs.disko.nixosModules.disko
    inputs.nixos-wsl.nixosModules.default
    inputs.tsnsrv.nixosModules.default
  ];
in
{
  configurations.home."sudha@0xnryn-laptop0" = {
    system = "x86_64-linux";
    module = {
      imports = [
        inputs.self.homeModules.sudha-gui
        inputs.self.homeModules.sudha-cli
      ];
    };
  };
  configurations.nixos = {
    "0xnryn-laptop0" = {
      system = "x86_64-linux";
      module = { ... }:
      let hostName = "0xnryn-laptop0"; in
      {
        networking = { inherit hostName; };
        sops.defaultSopsFile = ../secrets/${hostName}.yaml;
        sops.age.keyFile = "/etc/${hostName}.txt";
        imports = NixosMods ++ [
          # extraMods
          inputs.microvm.nixosModules.host
        ] ++ map (moduleName: inputs.self.nixosModules.${moduleName}) [
          "substituters"
          "networking"
          "workstation"
          "plasma"
          "lanzaboote"
          "ollama"
          "15ach6-nvidia"
        ];
      };
    };
    "0xnryn-usb0" = {
      system = "x86_64-linux";
      module = { ... }:
      let hostName = "0xnryn-usb0"; in
      {
        networking = { inherit hostName; };
        _module.args.target_disk = "/dev/disk/by-id/usb-REPLACE_WITH_YOUR_USB_ID";
        sops.defaultSopsFile = ../secrets/${hostName}.yaml;
        sops.age.keyFile = "/persist/etc/${hostName}.txt";
        sops.secrets."sudha-password".neededForUsers = true;
        users.users.sudha = { isNormalUser = true;
          hashedPasswordFile = config.sops.secrets."sudha-password".path;
          extraGroups = [ "wheel" "docker" "dialout" "tss" ];
        };
        imports = NixosMods ++ [
          inputs.microvm.nixosModules.host
        ] ++ map (moduleName: inputs.self.nixosModules.${moduleName}) [
          "usb-disko"
          "grub"
          "substituters"
          "networking"
          "workstation"
          "plasma"
        ];
      };
    };
    "0xnryn-laptop0-wsl" = {
      system = "x86_64-linux";
      module = { ... }:
      let hostName = "0xnryn-laptop0-wsl"; in
      {
        networking = { inherit hostName;};
        sops.defaultSopsFile = ../secrets/${hostName}.yaml;
        sops.age.keyFile = "/etc/${hostName}.txt";
        imports = NixosMods ++ [
          # extraMods
        ] ++ map (moduleName: inputs.self.nixosModules.${moduleName}) [
          "substituters" "workstation-wsl"
        ];
      };
    };
    "0xnryn-server0" = {
      system = "x86_64-linux";
      module = { ... }:
      let hostName = "0xnryn-server0"; in
      {
        networking = { inherit hostName;};
        _module.args.root_disk = "/dev/disk/by-id/ata-ST3500418AS_9VMVD6SC";
        sops.defaultSopsFile = ../secrets/${hostName}.yaml;
        sops.age.keyFile = "/etc/${hostName}.txt";
        microvm.host.enable = true;
        microvm.vms."0xnryn-microvm0" = {
          flake = inputs.self;
        };
        imports = NixosMods ++ [
          # extraMods
          inputs.microvm.nixosModules.host
        ] ++ map (moduleName: inputs.self.nixosModules.${moduleName}) [
          "substituters" "server" "mbr-disko" "networking"
          # "kiwix"
        ];
      };
    };
    "0xnryn-microvm0" = {
      system = "x86_64-linux";
      module = { ... }:
      let hostName = "0xnryn-microvm0"; in
      {
        nix = {
          enable = true;
          # Optional: reuse the host's nixpkgs store path so `nix run nixpkgs#...`
          # does not download and unpack a ~200 MB tarball into your 1024M tmpfs
          registry.nixpkgs.flake = inputs.nixpkgs;
        };
        networking = {
          inherit hostName;
          useDHCP = true; # Just ask microbr for an IP on boot
        };

        fileSystems."/" = {
          device = "none";
          fsType = "tmpfs";
          options = [ "defaults" "size=1024M" "mode=0755" ]; # Capped at 256MB to protect your 512MB RAM limit
        };
        sops.defaultSopsFile = ../secrets/${hostName}.yaml;
        sops.age.keyFile = "/etc/microvm/${hostName}.txt";
        fileSystems."/etc/microvm".neededForBoot = true;
        # MicroVM guest configuration
        microvm = {
          hypervisor = "qemu";
          vsock.cid = 3;
          mem = 1024; # 2GB RAM (adjustable based on host constraints)
          vcpu = 1;
          shares = [
            {
              tag = "ro-store";
              source = "/nix/store";
              mountPoint = "/nix/.ro-store";
            }
            {
              tag = "age-key-share";
              source = "/etc/microvm";
              mountPoint = "/etc/microvm";
              readOnly = true;
            }
          ];
          interfaces = [
            {
              type = "tap";
              id = "vm-microvm0";
              mac = "02:00:00:00:01:01";
            }
          ];
        };

        imports =
        NixosMods ++ [
          # extraMods
          inputs.microvm.nixosModules.microvm
        ] ++ map (moduleName: inputs.self.nixosModules.${moduleName}) [
          "substituters"
          "microvm"
          "networking"
        ];
      };
    };
  };
}
