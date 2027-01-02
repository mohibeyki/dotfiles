{
  lib,
  pkgs,
  ...
}:
let
  nvidiaProfile = "Limit Free Buffer Pool On Wayland Compositors";
in
{
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  environment.systemPackages = [ pkgs.xwayland-satellite ];

  xdg.portal.config.niri = {
    "org.freedesktop.impl.portal.FileChooser" = lib.mkForce [ "kde" ];
    "org.freedesktop.impl.portal.Secret" = lib.mkForce [ "kwallet" ];
  };

  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-niri.json".text = builtins.toJSON {
    rules = [
      {
        pattern = {
          feature = "procname";
          matches = "niri";
        };
        profile = nvidiaProfile;
      }
    ];
    profiles = [
      {
        name = nvidiaProfile;
        settings = [
          {
            key = "GLVidHeapReuseRatio";
            value = 0;
          }
        ];
      }
    ];
  };
}
