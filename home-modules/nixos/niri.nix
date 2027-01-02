{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.dotfiles) host session;
  inherit (config.home) pointerCursor;

  kdlString = value: builtins.toJSON value;
  outputName = monitor: kdlString (lib.removePrefix "desc:" monitor.output);

  vrr = {
    "0" = "";
    "1" = "variable-refresh-rate";
    "2" = "variable-refresh-rate on-demand=true";
    "3" = "variable-refresh-rate on-demand=true";
  };

  outputToKdl =
    monitor:
    let
      position = lib.splitString "x" monitor.position;
    in
    ''
      output ${outputName monitor} {
          mode ${kdlString monitor.mode}
          scale ${builtins.toJSON monitor.scale}
          position x=${builtins.elemAt position 0} y=${builtins.elemAt position 1}
          ${vrr.${toString monitor.vrr}}
      }
    '';

  mainMonitor = lib.findFirst (
    monitor: monitor.name == "main"
  ) (throw "dotfiles.host.monitors has no monitor with the name main") host.monitors;

  hostKdl = pkgs.writeText "host.kdl" ''
    ${lib.concatMapStrings outputToKdl host.monitors}
    workspace "games" {
        open-on-output ${outputName mainMonitor}
    }

    cursor {
        xcursor-theme ${kdlString pointerCursor.name}
        xcursor-size ${toString pointerCursor.size}
    }
  '';

  niriConfig = pkgs.runCommand "niri-config" { } ''
    mkdir $out
    cp ${./niri}/*.kdl $out/
    cp ${hostKdl} $out/host.kdl
    ${lib.getExe pkgs.niri} validate --config $out/config.kdl
  '';

  killFocusedWindow = pkgs.writeShellApplication {
    name = "niri-kill-focused-window";
    runtimeInputs = with pkgs; [
      jq
      xdotool
    ];
    text = ''
      pid="$(niri msg --json focused-window | jq -er .pid)"
      if [[ "$(cat "/proc/$pid/comm")" == *xwayland-sat* ]]; then
        pid="$(xdotool getactivewindow getwindowpid)"
      fi
      kill -9 "$pid"
    '';
  };

  environmentNames = lib.attrNames session.env;
  environmentAssignments = lib.mapAttrsToList (name: value: "${name}=${value}") session.env;
  systemctl = lib.getExe' pkgs.systemd "systemctl";
in
{
  xdg.configFile.niri = {
    source = niriConfig;
    recursive = true;
  };

  home.packages = [ killFocusedWindow ];

  systemd.user.services.niri-session-environment = {
    Unit = {
      Description = "Environment of the niri session";
      Before = [ "niri.service" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${systemctl} --user set-environment ${lib.escapeShellArgs environmentAssignments}";
      ExecStop = "${systemctl} --user unset-environment ${lib.escapeShellArgs environmentNames}";
    };
    Install.WantedBy = [ "niri.service" ];
  };
}
