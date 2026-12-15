{self, ...}: {
  flake.aspects.gotify-server.nixos = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) mkForce;

    inherit (pkgs.nur.repos.adam0) gotifyPlugins;

    inherit (vars) groundDomain;

    hostname = config.networking.hostName;
    secret = config.sops.placeholder;
    sopsFile = "${self}/secrets/gotify.yaml";
    templates = config.sops.templates;

    gotifyPluginsDrv = pkgs.symlinkJoin {
      name = "gotify-plugins";
      paths = [gotifyPlugins.authentik];
    };
  in {
    sops = {
      secrets = {
        "gotify/${hostname}/client_id" = {inherit sopsFile;};
        "gotify/${hostname}/client_secret" = {inherit sopsFile;};
      };

      templates."gotify.env".content = ''
        GOTIFY_OIDC_CLIENTID=${secret."gotify/${hostname}/client_id"}
        GOTIFY_OIDC_CLIENTSECRET=${secret."gotify/${hostname}/client_secret"}
      '';
    };

    services.gotify = {
      enable = true;
      stateDirectoryName = "gotify";

      environment = {
        GOTIFY_SERVER_PORT = 44407;
        GOTIFY_SERVER_SECURECOOKIE = "true";

        # Logs the client from X-Forwarded-For so CrowdSec sees the real address, not Traefik.
        GOTIFY_SERVER_TRUSTEDPROXIES = "127.0.0.1/32,::1";

        GOTIFY_OIDC_ENABLED = "true";
        GOTIFY_OIDC_ISSUER = "https://authentik.${groundDomain}/application/o/gotify/";
        GOTIFY_OIDC_LINK_BY_USERNAME = "true";
        GOTIFY_OIDC_REDIRECTURL = "https://gotify.${groundDomain}/auth/oidc/callback";

        GOTIFY_DATABASE_DIALECT = "postgres";
        GOTIFY_DATABASE_CONNECTION = "host=/run/postgresql user=gotify dbname=gotify sslmode=disable";
      };

      environmentFiles = [templates."gotify.env".path];
    };

    users = {
      groups.gotify = {};

      users.gotify = {
        group = "gotify";
        isSystemUser = true;
      };
    };

    networking.firewall.extraInputRules = ''
      # Allow containers to reach host Gotify.
      iifname "br-crowdsec" tcp dport 44407 accept
      iifname "podman*" tcp dport 44407 accept
    '';

    systemd.services.gotify-server = {
      after = [
        # keep-sorted start
        "authentik-worker.service"
        "authentik.service"
        "postgresql.service"
        "sops-install-secrets.service"
        "systemd-tmpfiles-setup.service"
        "traefik.service"
        # keep-sorted end
      ];

      wants = [
        # keep-sorted start
        "authentik-worker.service"
        "authentik.service"
        "postgresql.service"
        "sops-install-secrets.service"
        "systemd-tmpfiles-setup.service"
        "traefik.service"
        # keep-sorted end
      ];

      unitConfig = {
        StartLimitBurst = 60;
        StartLimitIntervalSec = "5min";
      };

      serviceConfig = {
        DynamicUser = mkForce false;
        User = "gotify";
        Group = "gotify";
        RestartSec = "5s";
        # CrowdSec's Gotify parser matches the syslog program name.
        SyslogIdentifier = "gotify";
      };
    };

    systemd.tmpfiles.rules = ["L+ /var/lib/gotify/data/plugins - - - - ${gotifyPluginsDrv}"];

    systemd.services.gotify-optimize-images = {
      description = "Optimize Gotify uploaded images";

      # keep-sorted start
      after = ["gotify-server.service"];
      requires = ["gotify-server.service"];
      # keep-sorted end

      serviceConfig = {
        Type = "oneshot";
        User = "gotify";
        Group = "gotify";
        ExecStart = "${pkgs.gotify-optimize-images}/bin/gotify-optimize-images";
      };
    };

    systemd.timers.gotify-optimize-images = {
      description = "Daily Gotify image optimization";

      wantedBy = ["timers.target"];

      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
