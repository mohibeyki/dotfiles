{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  configFiles = [
    "init.luau"
    "settings.luau"
  ];
  linkToRepo = name: {
    name = "omniwm/${name}";
    value.source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/workspace/personal/dotfiles/home-modules/omniwm/${name}";
  };
in
{
  xdg.configFile = lib.mkIf isDarwin (lib.listToAttrs (map linkToRepo configFiles));
}
