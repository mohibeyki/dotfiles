{
  lib,
  pkgs,
  ...
}:
{
  programs = {
    firefox.enable = true;
    kde-pim.enable = false;
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "mohi" ];
    };
  };

  services = {
    desktopManager.plasma6.enable = true;
    orca.enable = false;
    blueman = {
      enable = true;
    };

    gnome.gnome-keyring.enable = lib.mkForce false;
  };

  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
  };

  xdg.menus.enable = true;

  environment = {
    etc."1password/custom_allowed_browsers" = {
      text = ''
        brave
        brave-origin
      '';
      mode = "0755";
    };

    # https://github.com/NixOS/nixpkgs/issues/409986
    etc."xdg/menus/applications.menu".source =
      "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

    systemPackages =
      (with pkgs; [
        bind
        compsize
        curl
        easyeffects
        gparted
        kdiskmark
        killall
        lshw
        mousam
        p7zip
        shared-mime-info
        streamcontroller
        teamspeak6-client
        telegram-desktop
        transmission_4-gtk
        wayland-utils
        websocat
        wiremix
        wl-clipboard
      ])
      ++ (with pkgs.kdePackages; [
        ark
        baloo
        baloo-widgets
        breeze-icons
        dolphin
        dolphin-plugins
        filelight
        gwenview
        kate
        kdegraphics-thumbnailers
        kdf
        kio
        kio-admin
        kio-extras
        kio-fuse
        kservice
        okular
        partitionmanager
        plasma-integration
        qtsvg
        qtwayland
      ]);
  };
}
