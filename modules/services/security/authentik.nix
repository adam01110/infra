{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.authentik-nix = {
    url = "github:nix-community/authentik-nix";
    group = "services";
    excludeFollow = ["nixpkgs"];
  };

  flake.aspects.authentik.nixos = {
    # keep-sorted start
    config,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (vars) groundDomain;

    hostname = config.networking.hostName;
    secret = config.sops.placeholder;
    secretPrefix = "authentik/${hostname}";
    sopsFile = "${self}/secrets/authentik.yaml";
  in {
    imports = [inputs.authentik-nix.nixosModules.default];

    sops = {
      secrets = {
        # keep-sorted start
        "${secretPrefix}/email_token" = {inherit sopsFile;};
        "${secretPrefix}/proxy_token" = {inherit sopsFile;};
        "${secretPrefix}/secret_key" = {inherit sopsFile;};
        # keep-sorted end
      };

      templates = {
        "authentik.env" = {
          content = ''
            AUTHENTIK_SECRET_KEY=${secret."${secretPrefix}/secret_key"}
            AUTHENTIK_EMAIL__PASSWORD=${secret."${secretPrefix}/email_token"}
          '';
          # Server and worker must pick up a rotated secret key together.
          restartUnits = [
            # keep-sorted start
            "authentik-worker.service"
            "authentik.service"
            # keep-sorted end
          ];
        };

        "authentik-proxy.env" = {
          content = ''
            AUTHENTIK_HOST=https://authentik.${groundDomain}
            AUTHENTIK_TOKEN=${secret."${secretPrefix}/proxy_token"}
          '';
          restartUnits = ["authentik-proxy.service"];
        };
      };
    };

    services = {
      authentik = {
        enable = true;
        environmentFile = config.sops.templates."authentik.env".path;

        settings = {
          avatars = "gravatar";

          # Bind only to loopback; external access goes through Traefik.
          listen.listen_http = "127.0.0.1:9000";

          # Disable unrequired features.
          disable_startup_analytics = true;
          disable_update_check = true;
          error_reporting.enabled = false;

          email = {
            # keep-sorted start
            from = "send@zezura.xyz";
            host = "smtp.resend.com";
            port = 465;
            use_ssl = true;
            username = "resend";
            # keep-sorted end
          };
        };
      };

      authentik-proxy = {
        enable = true;
        environmentFile = config.sops.templates."authentik-proxy.env".path;
      };
    };

    systemd.services.authentik-worker.serviceConfig.TimeoutStopSec = "60s";
  };
}
