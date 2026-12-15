{self, ...}: {
  flake.aspects.dockhand.nixos = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) mkForce;

    hostname = config.networking.hostName;
    passwordSecret = "dockhand/${hostname}/database_password";
    secrets = config.sops.secrets;
    templates = config.sops.templates;
  in {
    sops = {
      secrets.${passwordSecret} = {
        sopsFile = "${self}/secrets/dockhand.yaml";

        # Re-applies the role password and reconnects with it after rotation.
        restartUnits = [
          # keep-sorted start
          "dockhand-postgres-password.service"
          "podman-dockhand.service"
          # keep-sorted end
        ];
      };

      templates."dockhand.env".content = ''
        DATABASE_URL=postgres://dockhand:${config.sops.placeholder.${passwordSecret}}@127.0.0.1:5432/dockhand
      '';
    };

    virtualisation.oci-containers.containers.dockhand = {
      hostname = "dockhand";
      image = "docker.io/fnsys/dockhand:latest";
      labels."io.containers.autoupdate" = "registry";

      extraOptions = [
        "--network=host"

        # Health check.
        "--health-cmd=curl -fsSo /dev/null http://127.0.0.1:3000/api/health || exit 1"
        "--health-interval=60s"
        "--health-retries=5"
        "--health-start-period=30s"
        "--health-timeout=5s"
      ];

      # Reclaim idle postgres.js sessions without reducing burst concurrency.
      environment.PGIDLE_TIMEOUT = "300";

      environmentFiles = [templates."dockhand.env".path];
      volumes = ["/var/lib/dockhand:/app/data"];
    };

    networking.firewall.interfaces.wg0.allowedTCPPorts = [3000];

    systemd = {
      tmpfiles.rules = ["d /var/lib/dockhand 0750 1001 1001 -"];

      services = {
        dockhand-postgres-password = {
          # keep-sorted start block=yes newline_separated=yes
          after = [
            # keep-sorted start
            "postgresql.service"
            "sops-install-secrets.service"
            # keep-sorted end
          ];

          before = ["podman-dockhand.service"];

          wantedBy = ["podman-dockhand.service"];

          wants = [
            # keep-sorted start
            "postgresql.service"
            "sops-install-secrets.service"
            # keep-sorted end
          ];
          # keep-sorted end

          script = ''
            set -eu
            password="$(${pkgs.coreutils}/bin/cat "$CREDENTIALS_DIRECTORY/database_password")"
            ${config.services.postgresql.package}/bin/psql --dbname postgres --command "ALTER USER dockhand WITH PASSWORD \$dockhand\$''${password}\$dockhand\$;"
          '';

          serviceConfig = {
            # keep-sorted start
            Group = "postgres";
            Type = "oneshot";
            User = "postgres";
            # keep-sorted end

            # keep-sorted start
            LoadCredential = ["database_password:${secrets.${passwordSecret}.path}"];
            RemainAfterExit = true;
            # keep-sorted end
          };
        };

        podman-dockhand = {
          stopIfChanged = false;

          # keep-sorted start
          after = ["dockhand-postgres-password.service"];
          wants = ["dockhand-postgres-password.service"];
          # keep-sorted end

          serviceConfig = {
            SuccessExitStatus = [143];
            TimeoutStopSec = mkForce "60s";
          };
        };
      };
    };
  };
}
