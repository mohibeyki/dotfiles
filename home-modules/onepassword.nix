{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;

  agentSock =
    if isDarwin then
      "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
    else
      "${config.home.homeDirectory}/.1password/agent.sock";

  onePasswordGui = lib.attrByPath [
    "programs"
    "_1password-gui"
    "package"
  ] pkgs._1password-gui osConfig;

  sshSigner =
    if isDarwin then
      "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
    else
      lib.getExe' onePasswordGui "op-ssh-sign";
in
{
  programs = {
    ssh.settings = {
      forwarded-agent = lib.hm.dag.entryBefore [ "*" ] {
        header = ''Match exec "test -n \"$SSH_CONNECTION\""'';
        IdentityAgent = "SSH_AUTH_SOCK";
      };
      "*".IdentityAgent = ''"${agentSock}"'';
    };

    git.signing.signer = sshSigner;

    fish.shellInit = ''
      if not set -q SSH_CONNECTION
        set -gx SSH_AUTH_SOCK "${agentSock}"
      end
    '';
  };

  systemd.user.sessionVariables = lib.mkIf isLinux {
    SSH_AUTH_SOCK = agentSock;
  };

  systemd.user.services."1password" = lib.mkIf isLinux {
    Unit = {
      Description = "1Password";
      After = [ "dms.service" ];
      PartOf = [ "dms.service" ];
    };
    Service = {
      ExecStart = pkgs.writeShellScript "1password-start" ''
        log="$HOME/.config/1Password/logs/1Password_rCURRENT.log"
        ${lib.getExe' onePasswordGui "1password"} --silent
        status=$?
        if [ "$status" -eq 0 ] && [ -f "$log" ] && tail -n 8 "$log" | grep -q "moved or replaced, exiting"; then
          exit 1
        fi
        exit "$status"
      '';
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "wayland-session@hyprland.desktop.target" ];
  };
}
