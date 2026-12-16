{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin system;
  appFiles = [
    "keys.json"
    "settings.json"
  ];
  linkToRepo = name: {
    name = "herdr-app/${name}";
    value.source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/workspace/personal/dotfiles/home-modules/herdr/${name}";
  };
in
{
  programs.herdr = {
    enable = true;
    package = inputs.llm-agents.packages.${system}.herdr;
    mutableSettings = true;
    settings.onboarding = false;
  };

  xdg.configFile = lib.mkIf isDarwin (lib.listToAttrs (map linkToRepo appFiles));
}
