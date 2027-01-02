{
  config,
  lib,
  ...
}:
let
  inherit (config.dotfiles) host;
  inherit (host) workspaces;

  inherit (import ./monitor-lua.nix { inherit lib; }) luaString monitorToLua;

  env = config.dotfiles.session.env // {
    HYPRCURSOR_THEME = "rose-pine-hyprcursor";
    HYPRCURSOR_SIZE = "24";
  };

  envToShell = name: value: "export ${name}=${lib.escapeShellArg value}";

  workspaceToLua = workspace: ''
    {
      id = ${luaString workspace.id},
      monitor = ${luaString workspace.monitor},
      default = ${if workspace.default then "true" else "false"},
      persistent = ${if workspace.persistent then "true" else "false"},
    },'';

  monitorOutputToLua = monitor: "[${luaString monitor.name}] = ${luaString monitor.output},";

in
{
  xdg.configFile = {
    "uwsm/env-hyprland".text = ''
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList envToShell env)}
      export HYPRLAND_NO_SD_VARS=1
      export HYPRLAND_NO_SD_TARGET=1
    '';
    "hypr/hyprland.lua".source = ./hypr/hyprland.lua;
    "hypr/bind-util.lua".source = ./hypr/bind-util.lua;
    "hypr/binds.lua".source = ./hypr/binds.lua;
    "hypr/binds-dux.lua".source = ./hypr/binds-dux.lua;
    "hypr/host.lua".source = ./hypr/host.lua;
    "hypr/rules.lua".source = ./hypr/rules.lua;
    "hypr/settings.lua".source = ./hypr/settings.lua;

    "hypr/generated-host.lua".text = ''
      return {
        monitorOutputs = {
      ${lib.concatStringsSep "\n" (map monitorOutputToLua host.monitors)}
        },

        monitors = {
      ${lib.concatStringsSep "\n" (map (m: "${monitorToLua "" m},") host.monitors)}
        },

        workspaces = {
      ${lib.concatStringsSep "\n" (map workspaceToLua workspaces)}
        },
      }
    '';
  };

  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    systemd.enable = false;
    configType = "lua";
  };

  home.file = {
    "Pictures/face.png".source = ../../assets/face.png;
    "Pictures/Wallpapers/wallpaper.jpg".source = ../../assets/wallpaper.jpg;
  };
}
