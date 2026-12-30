{ lib, pkgs, ... }:
{
  home.packages = [ pkgs.seafile-client ];

  # The client cannot see its own running instance through the Nix wrapper, and
  # a second copy kills the sync daemon of the first. Launch only the service.
  xdg.desktopEntries."com.seafile.seafile-applet" = {
    name = "Seafile";
    exec = "systemctl --user start seafile";
    icon = "seafile";
    categories = [
      "Network"
      "FileTransfer"
    ];
  };

  # Same session ordering as the 1password service, for the tray icon.
  systemd.user.services.seafile = {
    Unit = {
      Description = "Seafile";
      After = [ "dms.service" ];
      PartOf = [ "dms.service" ];
    };
    Service = {
      ExecStart = lib.getExe pkgs.seafile-client;
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "wayland-session@hyprland.desktop.target" ];
  };
}
