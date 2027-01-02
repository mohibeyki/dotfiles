{
  lib,
  ...
}:
let
  inherit (lib) types;
in
{
  options.dotfiles.session = {
    units = lib.mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "User units that mark the compositor sessions which start the desktop services.";
    };

    env = lib.mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "Environment variables shared by all compositor sessions.";
    };
  };

  options.dotfiles.host = {
    isNvidia = lib.mkOption {
      type = types.bool;
      default = false;
      description = "Whether the current host uses NVIDIA-specific settings.";
    };

    monitors = lib.mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            name = lib.mkOption { type = types.str; };
            output = lib.mkOption { type = types.str; };
            mode = lib.mkOption { type = types.str; };
            position = lib.mkOption { type = types.str; };
            scale = lib.mkOption { type = types.number; };
            bitdepth = lib.mkOption { type = types.int; };
            vrr = lib.mkOption { type = types.int; };
            cm = lib.mkOption {
              type = types.nullOr types.str;
              default = null;
            };
            icc = lib.mkOption {
              type = types.nullOr types.str;
              default = null;
            };
          };
        }
      );
      default = [ ];
      description = "Per-host monitor definitions for the compositors.";
    };

    workspaces = lib.mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            id = lib.mkOption {
              type = types.either types.int types.str;
              description = "Workspace id (e.g. 1 or \"special\").";
            };
            monitor = lib.mkOption {
              type = types.str;
              description = "Monitor output (usually desc:...).";
            };
            default = lib.mkOption {
              type = types.bool;
              default = false;
              description = "Whether this is the default workspace on its monitor.";
            };
            persistent = lib.mkOption {
              type = types.bool;
              default = false;
              description = "Whether the workspace stays alive when empty.";
            };
          };
        }
      );
      default = [ ];
      description = "Per-host Hyprland workspace assignments.";
    };

  };
}
