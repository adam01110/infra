{self, ...}: {
  flake.aspects.sshd.nixos = {
    # keep-sorted start
    config,
    lib,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (builtins) attrValues;
    inherit (lib) mkForce;

    inherit (vars) sshPublicKeys username;

    hostname = config.networking.hostName;
    hostKeyPath = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
  in {
    # Pre-generated so clients can pin the public half from vars.sshHostKeys.
    sops.secrets."ssh/${hostname}/host_mldsa44_ed25519_key" = {
      path = hostKeyPath;
      restartUnits = ["sshd.service"];
      sopsFile = "${self}/secrets/ssh.yaml";
    };

    users.users.${username}.openssh.authorizedKeys.keys = attrValues sshPublicKeys;

    services.openssh = {
      enable = true;

      openFirewall = false;
      ports = [2222];

      listenAddresses = [
        {addr = "::1";}
      ];

      # Only the post-quantum key; sops places it before sshd-keygen runs.
      hostKeys = [
        {
          path = hostKeyPath;
          type = "mldsa44-ed25519";
        }
      ];

      # Only keys declared in Nix, never ~/.ssh/authorized_keys.
      authorizedKeysFiles = mkForce ["/etc/ssh/authorized_keys.d/%u"];

      settings = {
        # keep-sorted start
        AllowUsers = [username];
        PermitRootLogin = "no";
        # keep-sorted end

        # keep-sorted start
        ChallengeResponseAuthentication = "no";
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
        PermitEmptyPasswords = "no";
        PubkeyAuthentication = "yes";
        # keep-sorted end

        # keep-sorted start
        MaxAuthTries = 3;
        MaxSessions = 4;
        # keep-sorted end

        # keep-sorted start
        AllowAgentForwarding = "no";
        AllowStreamLocalForwarding = "no";
        AllowTcpForwarding = "no";
        GatewayPorts = "no";
        PermitTunnel = "no";
        X11Forwarding = false;
        # keep-sorted end

        # keep-sorted start
        IgnoreRhosts = "yes";
        UseDns = false;
        # keep-sorted end

        # keep-sorted start
        ClientAliveCountMax = 0;
        ClientAliveInterval = 300;
        # keep-sorted end

        # keep-sorted start
        Compression = "no";
        PrintMotd = false;
        TCPKeepAlive = "no";
        # keep-sorted end
      };
    };
  };
}
