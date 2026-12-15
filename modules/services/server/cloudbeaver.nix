{self, ...}: {
  flake.aspects.cloudbeaver.nixos = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) mkForce;

    inherit (vars) groundDomain;

    hostname = config.networking.hostName;
    secrets = config.sops.secrets;
    templates = config.sops.templates;

    passwordSecret = "databases/${hostname}/cloudbeaver_password";
  in {
    sops = {
      secrets.${passwordSecret} = {
        sopsFile = "${self}/secrets/databases.yaml";
        # Re-applies the role password and reconnects with it after rotation.
        restartUnits = [
          # keep-sorted start
          "cloudbeaver-postgres-password.service"
          "podman-cloudbeaver.service"
          # keep-sorted end
        ];
      };

      templates."cloudbeaver.env".content = ''
        CLOUDBEAVER_DB_PASSWORD=${config.sops.placeholder.${passwordSecret}}
        CLOUDBEAVER_QM_DB_PASSWORD=${config.sops.placeholder.${passwordSecret}}
      '';
    };

    virtualisation.oci-containers.containers.cloudbeaver = {
      hostname = "cloudbeaver";
      image = "docker.io/dbeaver/cloudbeaver:latest";
      labels."io.containers.autoupdate" = "registry";

      extraOptions = [
        "--network=host"
        "--volume=${pkgs.pkgsStatic.curl}/bin/curl:/usr/bin/curl:ro"

        # Health check.
        "--health-cmd=curl -fsSo /dev/null http://127.0.0.1:8978/ || exit 1"
        "--health-interval=60s"
        "--health-retries=5"
        "--health-start-period=30s"
        "--health-timeout=5s"
      ];

      environment = {
        CB_SERVER_URL = "https://cloudbeaver.${groundDomain}";
        CLOUDBEAVER_APP_FORWARD_PROXY = "true";
        CLOUDBEAVER_DB_BACKUP_ENABLED = "false";
        CLOUDBEAVER_DB_DRIVER = "postgres-jdbc";
        # Bound the management pool, not users' interactive database sessions.
        CLOUDBEAVER_DB_MAX_CONNECTIONS = "5";
        CLOUDBEAVER_DB_MAX_IDLE_CONNECTIONS = "2";
        CLOUDBEAVER_DB_MIN_IDLE_CONNECTIONS = "1";
        CLOUDBEAVER_DB_SCHEMA = "public";
        CLOUDBEAVER_DB_URL = "jdbc:postgresql://127.0.0.1:5432/cloudbeaver";
        CLOUDBEAVER_DB_USER = "cloudbeaver";
        CLOUDBEAVER_QM_DB_BACKUP_ENABLED = "false";
        CLOUDBEAVER_QM_DB_DRIVER = "postgres-jdbc";
        CLOUDBEAVER_QM_DB_SCHEMA = "public";
        CLOUDBEAVER_QM_DB_URL = "jdbc:postgresql://127.0.0.1:5432/cloudbeaver";
        CLOUDBEAVER_QM_DB_USER = "cloudbeaver";
      };

      environmentFiles = [templates."cloudbeaver.env".path];
      volumes = ["/var/lib/cloudbeaver:/opt/cloudbeaver/workspace"];
    };

    systemd = {
      tmpfiles.rules = ["d /var/lib/cloudbeaver 0750 8978 8978 -"];

      services = {
        cloudbeaver-postgres-password = {
          # keep-sorted start block=yes newline_separated=yes
          after = [
            "postgresql.service"
            "sops-install-secrets.service"
          ];

          before = ["podman-cloudbeaver.service"];

          wantedBy = ["podman-cloudbeaver.service"];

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
            ${config.services.postgresql.package}/bin/psql --dbname postgres --command "ALTER USER cloudbeaver WITH PASSWORD \$cloudbeaver\$''${password}\$cloudbeaver\$;"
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

        podman-cloudbeaver = {
          stopIfChanged = false;

          # keep-sorted start
          after = ["cloudbeaver-postgres-password.service"];
          wants = ["cloudbeaver-postgres-password.service"];
          # keep-sorted end

          serviceConfig = {
            # keep-sorted start
            Restart = "on-failure";
            RestartForceExitStatus = [143];
            RestartSec = "10s";
            SuccessExitStatus = [143];
            TimeoutStopSec = mkForce "60s";
            # keep-sorted end
          };
        };
      };
    };
  };
}
