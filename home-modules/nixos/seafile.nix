{ lib, pkgs, ... }:
{
  home.packages = [ pkgs.seafile-client ];

  xdg.desktopEntries."com.seafile.seafile-applet" = {
    name = "Seafile";
    exec = "systemctl --user start seafile";
    icon = "seafile";
    categories = [
      "Network"
      "FileTransfer"
    ];
  };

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
