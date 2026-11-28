{ ... }:
{
  flake.nixosModules.plasma = { config, lib, pkgs, ... }:
  {
    # enable kde plasma
    services = {
      desktopManager.plasma6.enable = true;
      displayManager.plasma-login-manager.enable = true;
    };

    # Unlock KDE Wallet with LUKS password
    boot.initrd.systemd.enable = true;
    systemd.services.plasmalogin.serviceConfig.KeyringMode = "inherit";
    security.pam.services.plasmalogin-autologin.rules.auth = {
      systemd_loadkey = {
        order = 0;
        control = "optional";
        modulePath = "${pkgs.systemd}/lib/security/pam_systemd_loadkey.so";
      };
      plasmalogin = {
        order = 1;
        control = "include";
        modulePath = "plasmalogin";
      };
    };

    environment.systemPackages = with pkgs.kdePackages; [
        # KDE Utilities
        kcharselect # Character map
        kclock # Clock app
        kcolorchooser # Color picker
        kolourpaint # Simple paint program
        ksystemlog # System log viewer
        ktorrent
        kdeconnect-kde
        krecorder
        audiotube
        koko
        kmag
        neochat
        kmplot
        kfind
        kamoso
        kompare
        k3b
        kalk
        filelight
        # Hardware/System Utilities (Optional)
        isoimagewriter # Write hybrid ISOs to USB
        partitionmanager # Disk and partition management
    ];

    # Enable KWallet integration
    security.pam.services.kdewallet.enable = true;

    # Ensure D-Bus and libsecret are available for apps like Proton
    services.dbus.enable = true;
  };
}
  
