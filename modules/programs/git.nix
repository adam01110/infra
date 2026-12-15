{self, ...}: {
  flake.aspects.git.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) concatMapStrings mkIf;
    inherit
      (vars)
      # keep-sorted start
      email
      fullName
      gitPublicSigningKeys
      gitPublicSshKeys
      username
      # keep-sorted end
      ;

    # Upstream git omits the libsecret helper unless it is built in.
    git = pkgs.git.override {withLibsecret = true;};

    hostname = osConfig.networking.hostName;
    sopsFile = "${self}/secrets/git.yaml";
    signingKeyPath = "/home/${username}/.ssh/signing";

    # Only hosts listed in gitPublicSigningKeys sign commits.
    hasSigningKey = gitPublicSigningKeys ? ${hostname};
  in {
    sops = {
      secrets = {
        "git/college_forge_host" = {inherit sopsFile;};

        # Place the decrypted private key at a stable path used by ssh.
        "git/${hostname}/private_ssh_key" = {
          inherit sopsFile;
          path = "/home/${username}/.ssh/git";
        };

        "git/${hostname}/signing_ssh_key" = mkIf hasSigningKey {
          inherit sopsFile;
          path = signingKeyPath;
        };
      };

      # Keep private Git settings out of the Nix store.
      templates."git-config".content = ''
        [credential "https://${config.sops.placeholder."git/college_forge_host"}"]
          helper =
          helper = !glab auth git-credential
      '';
    };

    home.file = {
      ".ssh/git.pub".text = gitPublicSshKeys.${hostname};
      ".ssh/signing.pub" = mkIf hasSigningKey {text = gitPublicSigningKeys.${hostname};};

      # Lets git and jj verify signatures from every host.
      ".ssh/allowed_signers".text = concatMapStrings (key: "${email} namespaces=\"git\" ${key}\n") (builtins.attrValues gitPublicSigningKeys);
    };

    programs = {
      git = {
        enable = true;
        package = git;

        settings = {
          user = {
            inherit email;
            name = fullName;
            signingkey = mkIf hasSigningKey signingKeyPath;
          };

          gpg = {
            format = "ssh";
            ssh.allowedSignersFile = "~/.ssh/allowed_signers";
          };

          init.defaultBranch = "main";

          # keep-sorted start
          commit.gpgsign = hasSigningKey;
          tag.gpgSign = hasSigningKey;
          # keep-sorted end

          # Store generic https credentials via the desktop keyring.
          credential.helper = "${git}/libexec/git-core/git-credential-libsecret";
        };

        # Include private settings after the default credential helper.
        includes = [{inherit (config.sops.templates."git-config") path;}];
      };
    };
  };
}
