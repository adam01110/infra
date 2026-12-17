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
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit
      (lib)
      # keep-sorted start
      escapeShellArgs
      getExe
      getExe'
      # keep-sorted end
      ;
    inherit (pkgs) writeShellApplication writeShellScript;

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

    # Key files under ~/.ssh whose passphrases may live in GNOME Keyring.
    keyringKeys = [
      # keep-sorted start
      "college-forge"
      "college-forge-signing"
      "git"
      "server"
      "signing"
      # keep-sorted end
    ];

    # Answers ssh-add's passphrase prompt from GNOME Keyring.
    keyringAskpass = writeShellScript "ssh-askpass-keyring" ''
      exec ${getExe' pkgs.libsecret "secret-tool"} lookup ssh-key "$SSH_KEYRING_KEY"
    '';

    # Loads every key with a stored passphrase into ssh-agent, like gpg-agent did through pinentry.
    sshKeyringUnlock = writeShellApplication {
      name = "ssh-keyring-unlock";
      runtimeInputs = [
        # keep-sorted start
        config.services.ssh-agent.package
        pkgs.libsecret
        # keep-sorted end
      ];
      text = ''
        for name in ${escapeShellArgs keyringKeys}; do
          key="$HOME/.ssh/$name"
          [ -f "$key" ] || continue
          secret-tool lookup ssh-key "$name" >/dev/null 2>&1 || continue

          if ! SSH_KEYRING_KEY="$name" SSH_ASKPASS=${keyringAskpass} SSH_ASKPASS_REQUIRE=force ssh-add -q "$key" </dev/null; then
            printf 'failed to unlock %s\n' "$name" >&2
          fi
        done
      '';
    };

    # Saves one key's passphrase in GNOME Keyring, prompting for it.
    sshKeyringStore = writeShellApplication {
      name = "ssh-keyring-store";
      runtimeInputs = [pkgs.libsecret];
      text = ''
        name="''${1:?usage: ssh-keyring-store <key name in ~/.ssh>}"
        secret-tool store --label "SSH key passphrase: $name" ssh-key "$name"
      '';
    };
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

      "ssh/${hostname}/server_private_ssh_key" = {
        path = "/home/${username}/.ssh/server";
        sopsFile = "${self}/secrets/ssh.yaml";
      };
    };

    home.file.".ssh/server.pub".text = sshPublicKeys.${hostname};

    sops.templates."ssh-college-forge".content = ''
      Host ${config.sops.placeholder."git/college_forge_host"}
        IdentitiesOnly yes
        IdentityFile ~/.ssh/college-forge
        User git
    '';

    # Holds unlocked keys in memory, including the ML-DSA ones.
    services.ssh-agent.enable = true;

    home.packages = [sshKeyringStore];

    systemd.user.services.ssh-keyring-unlock = {
      Unit = {
        Description = "Load SSH keys with passphrases stored in GNOME Keyring";
        After = [
          # keep-sorted start
          "graphical-session.target"
          "sops-nix.service"
          "ssh-agent.service"
          # keep-sorted end
        ];
        PartOf = ["graphical-session.target"];
        Requires = ["ssh-agent.service"];
      };

      Service = {
        Type = "oneshot";
        ExecStart = getExe sshKeyringUnlock;
        Environment = ["SSH_AUTH_SOCK=%t/${config.services.ssh-agent.socket}"];
      };

      Install.WantedBy = ["graphical-session.target"];
    };

    programs.ssh = {
      enable = true;

      # Keep the default config disabled to quiet the upstream warning.
      enableDefaultConfig = false;
      includes = [config.sops.templates."ssh-college-forge".path];

      settings = {
        # Caches a key in ssh-agent after its passphrase is entered once.
        "*".AddKeysToAgent = "yes";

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
          IdentityFile = "~/.ssh/server";
          Port = 2201;
        };

        hilbert = {
          HostKeyAlias = "hilbert.${groundDomain}";
          HostName = "127.0.0.1";
          IdentitiesOnly = true;
          IdentityFile = "~/.ssh/server";
          Port = 2202;
        };
      };
    };
  };
}
