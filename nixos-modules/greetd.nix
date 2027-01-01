{
  config,
  pkgs,
  ...
}:
{
  services.displayManager = {
    defaultSession = "hyprland-uwsm";
    dux-greeter = {
      enable = true;
      compositor = {
        name = "hyprland";
        customConfig = ''
          hl.env("DMS_RUN_GREETER", "1")
          hl.env("HYPRLAND_NO_SD_VARS", "1")
          hl.env("HYPRLAND_NO_SD_TARGET", "1")
          hl.config({
            misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
            xwayland = { enabled = false },
          })

          local host = dofile("${
            config.home-manager.users.mohi.xdg.configFile."hypr/generated-host.lua".source
          }")
          for _, monitor in ipairs(host.monitors) do
            monitor.bitdepth = 8
            hl.monitor(monitor)
          end
        '';
      };
      configHome = "/home/mohi";
    };
  };

  security.pam.services.greetd.kwallet = {
    enable = true;
    package = pkgs.kdePackages.kwallet-pam;
  };
}
