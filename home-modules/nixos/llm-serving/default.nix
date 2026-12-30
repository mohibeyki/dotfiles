{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  port = 8095;
  baseUrl = "http://127.0.0.1:${toString port}";
  pluginId = "llmServing";
  defaultModel = "qwen";

  widgetDefaults = {
    pillStats = [
      "usage"
      "vram"
    ];
    popoutStats = [
      "usage"
      "vram"
      "temperature"
      "power"
      "history"
    ];
    pollSeconds = 2;
    statsWhenStopped = false;
  };

  strata = pkgs.callPackage ../../../packages/strata { inherit inputs; };
  dataDir = "${config.xdg.dataHome}/strata";
  stateDir = "${config.xdg.stateHome}/strata";

  models = import ./models.nix {
    inherit lib dataDir;
    inherit (strata) engines;
  };
  clientsOf = import ./clients.nix { inherit pkgs baseUrl; };

  unitOf = key: "llm-serving-${key}";
  serviceOf = key: "${unitOf key}.service";
  modelKeys = [ defaultModel ] ++ lib.remove defaultModel (lib.attrNames models);

  setup = pkgs.writeShellScriptBin "strata-setup" ''
    exec ${lib.getExe strata.setup} ${lib.escapeShellArg dataDir} "$@"
  '';

  isHealthy = "curl -sf ${baseUrl}/v1/models >/dev/null && curl -sf ${baseUrl}/health >/dev/null";

  healthScript =
    name: text:
    pkgs.writeShellApplication {
      inherit name text;
      runtimeInputs = [
        pkgs.coreutils
        pkgs.curl
      ];
    };

  waitUntilHealthy = healthScript "llm-serving-wait-until-healthy" ''
    # A stop during the load is not a failure.
    trap 'exit 0' INT
    until ${isHealthy}; do
      kill -0 "$MAINPID" 2>/dev/null || exit 1
      sleep 1
    done
  '';

  mkService =
    key: model:
    let
      runConfig = "${stateDir}/${key}.json";
      serverConfig = pkgs.writers.writeJSON "strata-${key}.json" (
        model.server
        // {
          cwd = stateDir;
          model_name = model.id;
          log = "${stateDir}/${key}-engine.log";
          inherit port;
          open_browser = false;
        }
      );
      prepareStart = healthScript "${unitOf key}-prepare-start" ''
        for file in ${lib.escapeShellArgs model.requiredFiles}; do
          if [[ ! -e $file ]]; then
            echo "Missing model file: $file. Run strata-setup ${key}." >&2
            exit 1
          fi
        done
        if ${isHealthy}; then
          echo "A different server already uses ${baseUrl}. Stop it first." >&2
          exit 1
        fi
        install -Dm600 ${serverConfig} ${lib.escapeShellArg runConfig}
      '';
      otherKeys = lib.remove key (lib.attrNames models);
    in
    lib.nameValuePair (unitOf key) {
      Unit = {
        Description = "Local model server: ${model.title}";
        X-SwitchMethod = "keep-old";
        # One model at a time. The order makes the old one stop before the new one starts.
        Conflicts = map serviceOf otherKeys;
        After = map serviceOf (lib.filter (other: other < key) otherKeys);
      };
      Service = {
        Type = "exec";
        ExecStartPre = lib.getExe prepareStart;
        ExecStart = lib.escapeShellArgs [
          (lib.getExe strata.server)
          "--engine"
          "strata"
          "--config"
          runConfig
          "--host"
          "127.0.0.1"
          "--port"
          (toString port)
          "--offline"
        ];
        ExecStartPost = lib.getExe waitUntilHealthy;
        Environment = [
          "DO_NOT_TRACK=1"
          "HF_HUB_DISABLE_TELEMETRY=1"
          "HF_HUB_OFFLINE=1"
          "PATH=/run/current-system/sw/bin"
        ]
        ++ model.environment;
        KillSignal = "SIGINT";
        TimeoutStartSec = "15min";
        TimeoutStopSec = "90s";
        Restart = "no";
      };
    };

  ensureServer = "__llm_serving_ensure_server";
  allServices = lib.concatMapStringsSep " " serviceOf modelKeys;
  allLabels = lib.concatMapStringsSep " " (key: models.${key}.label) modelKeys;

  mkFishFunctions =
    key: model:
    let
      clients = clientsOf key model;
      piThinking = lib.optionalString (
        model.pi.defaultThinking != null
      ) "--thinking ${model.pi.defaultThinking} ";
      start = "${ensureServer} ${serviceOf key} ${model.label}; or return";
    in
    {
      "opencode-${key}" = {
        description = "OpenCode with the local ${model.label} model";
        body = ''
          ${start}
          OPENCODE_CONFIG=${clients.openCodeConfig} OPENCODE_DISABLE_AUTOUPDATE=1 opencode --standalone $argv
        '';
      };
      "pi-${key}" = {
        description = "Pi with the local ${model.label} model";
        body = ''
          ${start}
          PI_SKIP_VERSION_CHECK=1 pi -e ${clients.piProvider} --model ${clients.modelRef} ${piThinking}$argv
        '';
      };
    };

  widgetData = {
    enabled = true;
    nvidiaSmi = "/run/current-system/sw/bin/nvidia-smi";
    models = map (key: {
      inherit key;
      unit = serviceOf key;
      inherit (models.${key})
        label
        title
        description
        icon
        context
        ;
    }) modelKeys;
  }
  // widgetDefaults;
in
{
  home.packages = [ setup ];

  systemd.user.services = lib.mapAttrs' mkService models;

  programs.fish.functions = lib.mergeAttrsList (lib.mapAttrsToList mkFishFunctions models) // {
    ${ensureServer} = {
      argumentNames = [
        "wanted"
        "label"
      ];
      body = ''
        systemctl --user is-active --quiet $wanted; and return
        set --local units ${allServices}
        set --local labels ${allLabels}
        for index in (seq (count $units))
            set --local other $units[$index]
            test $other = $wanted; and continue
            contains -- (systemctl --user is-active $other) active activating; or continue
            if not isatty stdin
                echo "$other is running. Stop it first: systemctl --user stop $other" >&2
                return 1
            end
            read --local --prompt-str "$labels[$index] is running. Switch to $label? [y/N] " answer
            string match -qir '^y(es)?$' -- $answer; or return 1
        end
        echo "Starting $label. The model load takes a while."
        if not systemctl --user start $wanted
            echo "The server did not start. See: journalctl --user -u $wanted" >&2
            return 1
        end
      '';
    };
  };

  programs.dank-material-shell.plugins.${pluginId} = {
    enable = true;
    src = ./plugin;
  };

  # The plugin options of Dux cannot enable only one plugin.
  xdg.configFile."dms/plugin_settings.json".source =
    (pkgs.formats.json { }).generate "plugin_settings.json"
      { ${pluginId} = widgetData; };
}
