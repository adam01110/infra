{
  # keep-sorted start
  lib,
  self,
  # keep-sorted end
  ...
}: {
  # Pins each server's host key system-wide.
  flake.aspects.ssh.nixos = {vars, ...}: {
    programs.ssh.knownHosts =
      lib.mapAttrs (host: publicKey: {
        inherit publicKey;
        hostNames = ["${host}.${vars.groundDomain}"];
      })
      vars.sshHostKeys;
  };

  flake.aspects.ssh.homeManager = {
    # keep-sorted start
    config,
    osConfig,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit
      (vars)
      # keep-sorted start
      groundDomain
      sshPublicKeys
      username
      # keep-sorted end
      ;

    hostname = osConfig.networking.hostName;
    sopsFile = "${self}/secrets/git.yaml";
  in {
    sops.secrets = {
      "git/college_forge_host" = {inherit sopsFile;};
      "git/${hostname}/college_forge/private_ssh_key" = {
        inherit sopsFile;
        path = "/home/${username}/.ssh/college-forge";
      };
      "git/${hostname}/college_forge/public_ssh_key" = {
        inherit sopsFile;
        path = "/home/${username}/.ssh/college-forge.pub";
      };

      # Set per repository as signing key for college forge work.
      "git/${hostname}/college_forge/signing_ssh_key" = {
        inherit sopsFile;
        path = "/home/${username}/.ssh/college-forge-signing";
      };
      "git/${hostname}/college_forge/public_signing_ssh_key" = {
        inherit sopsFile;
        path = "/home/${username}/.ssh/college-forge-signing.pub";
      };

      "ssh/${hostname}/euclid_private_ssh_key" = {
        path = "/home/${username}/.ssh/euclid";
        sopsFile = "${self}/secrets/ssh.yaml";
      };
    };

    home.file.".ssh/euclid.pub".text = sshPublicKeys.${hostname};

    sops.templates."ssh-college-forge".content = ''
      Host ${config.sops.placeholder."git/college_forge_host"}
        IdentitiesOnly yes
        IdentityFile ~/.ssh/college-forge
        User git
    '';

    programs.ssh = {
      enable = true;

      # Keep the default config disabled to quiet the upstream warning.
      enableDefaultConfig = false;
      includes = [config.sops.templates."ssh-college-forge".path];

      settings = {
        "github.com" = {
          HostName = "github.com";
          IdentityFile = "~/.ssh/git";
        };

        "knot.${groundDomain}" = {
          HostName = "knot.${groundDomain}";
          IdentityFile = "~/.ssh/git";
          Port = 2223;
          User = "git";
        };

        "tangled.org" = {
          HostName = "tangled.org";
          IdentityFile = "~/.ssh/git";
        };

        euclid = {
          HostKeyAlias = "euclid.${groundDomain}";
          HostName = "127.0.0.1";
          IdentitiesOnly = true;
          IdentityFile = "~/.ssh/euclid";
          Port = 2201;
        };
      };
    };
  };
}
