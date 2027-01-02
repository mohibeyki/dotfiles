{ lib }:
let
  luaString = value: builtins.toJSON value;

  monitorToLua =
    extra: monitor:
    let
      field = name: value: "  ${name} = ${value},";
      optional =
        name: lib.optional (monitor.${name} or null != null) (field name (luaString monitor.${name}));
    in
    lib.concatStringsSep "\n" (
      [ "{" ]
      ++ [
        (field "output" (luaString monitor.output))
        (field "mode" (luaString monitor.mode))
        (field "position" (luaString monitor.position))
        (field "scale" (luaString monitor.scale))
        (field "bitdepth" (toString monitor.bitdepth))
        (field "vrr" (toString monitor.vrr))
      ]
      ++ optional "cm"
      ++ optional "icc"
      ++ lib.optional (extra != "") "  ${extra}"
      ++ [ "}" ]
    );
in
{
  inherit luaString monitorToLua;
}
