{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.dotfiles.session) units;
in
{
  programs.dank-material-shell = {
    enable = true;
    enableDynamicTheming = false;
    enableCalendarEvents = true;
    enableSystemMonitoring = true;
    enableVPN = true;
    enableAudioWavelength = true;
    systemd = {
      enable = true;
      target = builtins.head units;
    };

    settings = {
      configVersion = 17;
      currentThemeName = "purple";
      barConfigs = [
        {
          id = "default";
          name = "Main Bar";
          enabled = true;
          position = 0;
          screenPreferences = [ "all" ];
          showOnLastDisplay = true;
          leftWidgets = [
            "launcherButton"
            "workspaceSwitcher"
            "focusedWindow"
          ];
          centerWidgets = [
            "music"
            "clock"
            "weather"
          ];
          rightWidgets = [
            "llmServing"
            "systemTray"
            "clipboard"
            {
              id = "sysmon";
              enabled = true;
              metrics = [
                {
                  device = "cpu";
                  vals = [ "usage" ];
                }
                {
                  device = "memory";
                  vals = [ "used" ];
                }
              ];
              separator = "separate";
            }
            "notificationButton"
            "battery"
            "controlCenterButton"
          ];
          spacing = 4;
          innerPadding = 2;
          barInsetPadding = -1;
          barLengthPadding = 0;
          barLengthMode = "full";
          barLengthPercent = 80;
          bottomGap = 0;
          attachToScreenEdge = false;
          followInterfaceStyle = true;
          transparency = 1.0;
          surfaceColor = "default";
          surfaceCustomColor = "#6750A4";
          widgetFollowInterfaceStyle = true;
          widgetTransparency = 1.0;
          squareCorners = false;
          noBackground = false;
          widgetStyle = "pills";
          maximizeWidgetIcons = false;
          maximizeWidgetText = false;
          widgetPadding = 8;
          batteryColorMode = "lowcharging";
          gothCornersEnabled = false;
          gothCornerRadiusOverride = false;
          gothCornerRadiusValue = 12;
          connectedPopouts = false;
          borderEnabled = false;
          borderColor = "surfaceText";
          borderOpacity = 1.0;
          borderThickness = 1;
          widgetOutlineEnabled = false;
          widgetOutlineColor = "primary";
          widgetOutlineOpacity = 1.0;
          widgetOutlineThickness = 1;
          fontScale = 1.0;
          iconScale = 1.0;
          autoHide = false;
          autoHideStrict = false;
          autoHideDelay = 250;
          showOnWindowsOpen = false;
          openOnOverview = false;
          visible = true;
          popupGapsAuto = true;
          popupGapsManual = 4;
          maximizeDetection = true;
          useOverlayLayer = false;
          hideOnFullscreen = false;
          scrollEnabled = true;
          scrollXBehavior = "focusWindow";
          scrollYBehavior = "workspace";
          scrollBrightnessStep = 5;
          scrollExtendToEdge = true;
          avoidNotch = true;
          middleClickAction = "none";
          rightClickAction = "edit-widgets";
          clickActionFollowMouse = false;
          shadowIntensity = 0;
          shadowOpacity = 60;
          shadowColorMode = "default";
          shadowCustomColor = "#000000";
          shadowDirectionMode = "inherit";
          shadowDirection = "top";
          clickThrough = false;
          hoverPopouts = false;
          hoverPopoutDelay = 150;
        }
      ];
    };

    clipboardSettings = {
      maxHistory = 50;
      maxEntrySize = 5242880;
      disabled = false;
      disableHistory = false;
      disablePersist = false;
    };

    plugins = {
      dankKDEConnect.enable = true;
      dockerManager.enable = true;
      quickCapture.enable = true;
      calculator.enable = true;
    };
  };

  home.packages = [
    inputs.dgop.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs.kdePackages.kdeconnect-kde
    pkgs.gpu-screen-recorder
    pkgs.wf-recorder
    pkgs.ffmpeg
    pkgs.imagemagick
    pkgs.img2pdf
    pkgs.tesseract
    pkgs.zbar
  ];

  systemd.user.services.dms = {
    Unit = {
      After = lib.mkForce [
        "wayland-wm@hyprland.desktop.service"
        "wayland-session-waitenv.service"
        "niri.service"
      ];
      PartOf = lib.mkForce (units ++ [ "graphical-session.target" ]);
    };
    Install.WantedBy = lib.mkForce units;
  };
}
