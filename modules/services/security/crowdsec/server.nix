{self, ...}: {
  flake.aspects.crowdsec-server.nixos = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit
      (lib)
      # keep-sorted start
      getExe
      mkForce
      mkMerge
      # keep-sorted end
      ;
    hostname = config.networking.hostName;
    secrets = config.sops.secrets;
    sopsFile = "${self}/secrets/crowdsec.yaml";
    templates = config.sops.templates;

    dataDir = "/var/lib/crowdsec/data";
    lapiPort = 8080;
    metricsPort = 6060;
    proxyPort = "12346";

    setupDeps = [
      # keep-sorted start
      "postgresql.service"
      "sops-install-secrets.service"
      # keep-sorted end
    ];

    setupUnit = {
      after = setupDeps;
      wants = setupDeps;
    };
  in {
    imports = [self.modules.nixos.crowdsec-base];

    nixpkgs.overlays = [self.overlays.crowdsec-blocklist-import];

    sops = {
      secrets = {
        # keep-sorted start
        "crowdsec/${hostname}/console_enroll_key" = {inherit sopsFile;};
        "crowdsec/${hostname}/gotify_api_key" = {inherit sopsFile;};
        "traefik/${hostname}/crowdsec_bouncer_key".sopsFile = "${self}/secrets/traefik.yaml";
        # keep-sorted end
      };

      templates."crowdsec-blocklist-import-env" = {
        mode = "0640";
        owner = config.services.crowdsec.user;
        group = config.services.crowdsec.group;
        path = "/etc/crowdsec/blocklist-import.env";
        content = ''
          WEBHOOK_TYPE: "generic"
          WEBHOOK_URL=http://127.0.0.1:${proxyPort}
        '';
      };
    };

    networking.firewall.interfaces = {
      ${config.services.homelabWireguard.interface}.allowedTCPPorts = [lapiPort];
      br-crowdsec.allowedTCPPorts = [
        metricsPort
        lapiPort
      ];
    };

    services = {
      crowdsec.settings = {
        config = {
          api.server = {
            # Accepts remote clients only through the WireGuard firewall rule.
            listen_uri = "0.0.0.0:${toString lapiPort}";

            online_client.credentials_path = "${dataDir}/online_api_credentials.yaml";
          };

          db_config = {
            # Limit LAPI bursts to leave capacity for other services.
            max_open_conns = 10;
            db_name = "crowdsec";
            db_path = "/run/postgresql";
            type = "pgx";
            user = "crowdsec";
          };

          prometheus = {
            enabled = true;
            level = "full";
            listen_addr = "0.0.0.0";
            listen_port = metricsPort;
          };
        };

        console.enrollKeyFile = secrets."crowdsec/${hostname}/console_enroll_key".path;

        profiles = [
          {
            decisions = [
              {
                duration = "4h";
                type = "ban";
              }
            ];

            filters = [''Alert.Remediation == true && Alert.GetScope() == "Ip"''];
            name = "default_ip_remediation";
            on_success = "break";
          }

          {
            decisions = [
              {
                duration = "4h";
                type = "ban";
              }
            ];

            filters = [''Alert.Remediation == true && Alert.GetScope() == "Range"''];
            name = "default_ip_remediation";
            on_success = "break";
          }
        ];
      };

      crowdsec-firewall-bouncer = {
        enable = true;
        registerBouncer.enable = true;
        createRulesets = true;
      };

      crowdsec-blocklist-import = {
        enable = true;
        allowListGithub = true;
      };
    };

    systemd.services = {
      crowdsec = setupUnit;
      crowdsec-setup = setupUnit;

      # Reloading leaves AppSec acquisition stopped on CrowdSec 1.7.8.
      # uptrail: github:crowdsecurity/crowdsec#4739 until=closed
      crowdsec-update-hub.serviceConfig.ExecStartPost = mkForce ["+systemctl restart crowdsec.service"];

      crowdsec-blocklist-import-frequent = {
        after = [
          # keep-sorted start
          "crowdsec-blocklist-gotify-proxy.service"
          "crowdsec-firewall-bouncer-register.service"
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];
        wants = [
          # keep-sorted start
          "crowdsec-blocklist-gotify-proxy.service"
          "crowdsec-firewall-bouncer-register.service"
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];

        serviceConfig = {
          EnvironmentFile = templates."crowdsec-blocklist-import-env".path;
          StateDirectory = mkForce [];

          ReadWritePaths = [
            # keep-sorted start
            "/var/lib/crowdsec"
            "/var/lib/crowdsec-firewall-bouncer-register"
            # keep-sorted end
          ];
        };
      };

      crowdsec-blocklist-import-limited = {
        after = [
          # keep-sorted start
          "crowdsec-blocklist-gotify-proxy.service"
          "crowdsec-firewall-bouncer-register.service"
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];
        wants = [
          # keep-sorted start
          "crowdsec-blocklist-gotify-proxy.service"
          "crowdsec-firewall-bouncer-register.service"
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];

        serviceConfig = {
          EnvironmentFile = templates."crowdsec-blocklist-import-env".path;
          StateDirectory = mkForce [];

          ReadWritePaths = [
            # keep-sorted start
            "/var/lib/crowdsec"
            "/var/lib/crowdsec-firewall-bouncer-register"
            # keep-sorted end
          ];
        };
      };

      crowdsec-blocklist-gotify-proxy = {
        description = "Transform blocklist-import webhook payload for Gotify";

        after = [
          # keep-sorted start
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];
        stopIfChanged = false;
        wants = [
          # keep-sorted start
          "gotify-server.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];

        wantedBy = [
          # keep-sorted start
          "crowdsec-blocklist-import-frequent.service"
          "crowdsec-blocklist-import-limited.service"
          # keep-sorted end
        ];

        serviceConfig = {
          # keep-sorted start
          DynamicUser = true;
          ExecStart = "${getExe pkgs.socat} TCP-LISTEN:${proxyPort},bind=127.0.0.1,fork,reuseaddr SYSTEM:${getExe pkgs.crowdsec-blocklist-gotify-proxy}";
          LoadCredential = ["gotify_api_key:${secrets."crowdsec/${hostname}/gotify_api_key".path}"];
          Restart = "on-failure";
          SuccessExitStatus = [143];
          Type = "simple";
          # keep-sorted end
        };
      };

      # PostgreSQL local socket access.
      crowdsec-firewall-bouncer-register.serviceConfig.RestrictAddressFamilies = mkForce ["AF_UNIX"];

      crowdsec-traefik-bouncer = {
        description = "Register Traefik CrowdSec bouncer";

        # keep-sorted start block=yes newline_separated=yes
        after = [
          # keep-sorted start
          "crowdsec.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];

        before = ["traefik.service"];

        wantedBy = ["traefik.service"];

        wants = [
          # keep-sorted start
          "crowdsec.service"
          "sops-install-secrets.service"
          # keep-sorted end
        ];
        # keep-sorted end

        script = ''
          set -eu

          attempt=1
          while [ "$attempt" -le 30 ]; do
            if ${pkgs.crowdsec}/bin/cscli bouncers list | ${pkgs.gnugrep}/bin/grep -q "traefik-bouncer"; then
              exit 0
            fi

            if ${pkgs.crowdsec}/bin/cscli bouncers add "traefik-bouncer" --key "$(${pkgs.coreutils}/bin/cat "$CREDENTIALS_DIRECTORY/traefik_bouncer_key")" >/dev/null; then
              exit 0
            fi

            attempt=$((attempt + 1))
            ${pkgs.coreutils}/bin/sleep 2
          done

          ${pkgs.crowdsec}/bin/cscli bouncers list
          exit 1
        '';

        serviceConfig = mkMerge [
          {
            StateDirectory = mkForce [];

            ReadWritePaths = [
              # keep-sorted start
              "/var/lib/crowdsec"
              dataDir
              # keep-sorted end
            ];
          }

          {
            # keep-sorted start
            DynamicUser = true;
            Group = config.services.crowdsec.group;
            User = config.services.crowdsec.user;
            # keep-sorted end

            # keep-sorted start
            LoadCredential = ["traefik_bouncer_key:${secrets."traefik/${hostname}/crowdsec_bouncer_key".path}"];
            RemainAfterExit = true;
            Type = "oneshot";
            # keep-sorted end
          }
        ];
      };
    };
  };
}
