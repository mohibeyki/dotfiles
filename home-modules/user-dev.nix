{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages =
    with agents;
    [
      opencode
      pi
      grok
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ claude-code ];
}
