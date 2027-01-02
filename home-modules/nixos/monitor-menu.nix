{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ./monitor-lua.nix { inherit lib; }) luaString monitorToLua;

  monitorData = pkgs.writeText "monitor-menu.json" (
    builtins.toJSON (
      map (monitor: {
        inherit (monitor) name;
        description = lib.removePrefix "desc:" monitor.output;
        onLua = "hl.monitor(${monitorToLua "disabled = false," monitor})";
        offLua = "hl.monitor({ output = ${luaString monitor.output}, disabled = true })";
      }) config.dotfiles.host.monitors
    )
  );

  monitorMenu = pkgs.writeShellApplication {
    name = "monitor-menu";
    runtimeInputs = with pkgs; [
      jq
      libnotify
      util-linux
    ];
    runtimeEnv.MONITOR_DATA = monitorData;
    text = builtins.readFile ./monitor-menu/monitor-menu.sh;
  };
in
{
  home.packages = [ monitorMenu ];
}
