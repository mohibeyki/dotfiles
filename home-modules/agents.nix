{ lib, pkgs, ... }:
let
  globalAgentRules.source = ./AGENTS.md;
  claudeSettings = (pkgs.formats.json { }).generate "claude-settings.json" {
    attribution = {
      commit = "";
      pr = "";
    };
  };
  mergeClaudeSettings = pkgs.writeShellApplication {
    name = "merge-claude-settings";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = ''
      settings="$HOME/.claude/settings.json"
      mkdir -p "$HOME/.claude"
      merged="$(mktemp "$settings.XXXXXX")"
      trap 'rm -f "$merged"' EXIT

      current="$settings"
      [ -e "$settings" ] || current=/dev/null

      jq --slurp --slurpfile managed ${claudeSettings} \
        '(.[0] // {}) * $managed[0]' "$current" > "$merged"
      mv "$merged" "$settings"
    '';
  };
in
{
  home.file = {
    ".claude/CLAUDE.md" = globalAgentRules;
    ".pi/agent/AGENTS.md" = globalAgentRules;
  };

  home.activation.mergeClaudeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe mergeClaudeSettings} || warnEcho "Could not update Claude Code settings"
  '';
}
