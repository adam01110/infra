{
  flake.aspects.jujutsu.homeManager = {
    # keep-sorted start
    lib,
    osConfig,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) mkIf;
    inherit
      (vars)
      # keep-sorted start
      email
      fullName
      gitPublicSigningKeys
      username
      # keep-sorted end
      ;

    hostname = osConfig.networking.hostName;
    hasSigningKey = gitPublicSigningKeys ? ${hostname};
  in {
    programs.jujutsu = {
      enable = true;

      settings = {
        aliases = {
          # keep-sorted start block=yes newline_separated=yes
          clone = {
            definition = ["git" "clone"];
            doc = "Clone a Git repository";
          };

          init = {
            definition = ["git" "init"];
            doc = "Initialize a Git-backed repository";
          };

          pull = {
            definition = ["util" "exec" "--" "bash" "-c" "jj git fetch && jj rebase -d 'trunk()'"];
            doc = "Fetch and rebase onto the remote trunk";
          };

          push = {
            definition = ["git" "push"];
            doc = "Push to a Git remote";
          };

          remote = {
            definition = ["git" "remote"];
            doc = "Manage Git remotes";
          };
          # keep-sorted end
        };

        # Signs your unsigned commits only on push, so the key passphrase is asked once per push, not per rewrite.
        revsets.git-sign-on-push = mkIf hasSigningKey "~signed() & mine()";

        # Keys and allowed signers are placed by the git aspect.
        signing = {
          backend = "ssh";
          backends.ssh.allowed-signers = "/home/${username}/.ssh/allowed_signers";
          behavior = "drop";
          key = mkIf hasSigningKey "/home/${username}/.ssh/signing";
        };

        ui.default-command = "log";

        user = {
          inherit email;
          name = fullName;
        };
      };
    };
  };
}
