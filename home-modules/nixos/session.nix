{ config, lib, ... }:
{
  dotfiles.session = {
    units = [
      "wayland-session@hyprland.desktop.target"
      "niri.service"
    ];

    env = {
      ELECTRON_OZONE_PLATFORM_HINT = "auto";
      NIXOS_OZONE_WL = "1";
    }
    // lib.optionalAttrs config.dotfiles.host.isNvidia {
      LIBVA_DRIVER_NAME = "nvidia";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      NVD_BACKEND = "direct";
    };
  };
}
