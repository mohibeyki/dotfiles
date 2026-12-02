_:
let
  signingKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJWAa0kKyejpLeHARiBUsnJvzgljWIzBJnGm2BcueVWk";
in
{
  programs.git = {
    enable = true;
    ignores = [ ".DS_Store" ];

    signing = {
      format = "ssh";
      signByDefault = true;
      key = signingKey;
      # signer is set by onepassword.nix.
      allowedSigners = ''
        mohibeyki@gmail.com namespaces="git" ${signingKey}
      '';
    };

    settings = {
      user = {
        name = "Mohi Beyki";
        email = "mohibeyki@gmail.com";
      };

      alias = {
        co = "checkout";
        ci = "commit";
        st = "status";
        br = "branch";
        hist = "log --pretty=format:'%h %ad | %s%d [%an]' --graph --date=short";
      };

      init.defaultBranch = "main";
      push.autoSetupRemote = true;
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings.git_protocol = "ssh";
  };
}
