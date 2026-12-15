{self, ...}: {
  flake.aspects.traefik.nixos = {config, ...}: let
    hostname = config.networking.hostName;
    secret = config.sops.placeholder;
    sopsFile = "${self}/secrets/traefik.yaml";
    templates = config.sops.templates;
  in {
    sops = {
      secrets = {
        # keep-sorted start block=yes newline_separated=yes
        "traefik/${hostname}/crowdsec_bouncer_key" = {
          inherit sopsFile;
          owner = "traefik";
          mode = "0400";
        };

        "traefik/${hostname}/porkbun_api_key" = {inherit sopsFile;};

        "traefik/${hostname}/porkbun_secret_api_key" = {inherit sopsFile;};
        # keep-sorted end
      };

      templates."traefik.env".content = ''
        PORKBUN_API_KEY=${secret."traefik/${hostname}/porkbun_api_key"}
        PORKBUN_SECRET_API_KEY=${secret."traefik/${hostname}/porkbun_secret_api_key"}
      '';
    };

    services.traefik = {
      # keep-sorted start block=yes newline_separated=yes
      enable = true;

      environmentFiles = [templates."traefik.env".path];

      group = "podman";
      # keep-sorted end
    };

    networking.firewall.allowedTCPPorts = [
      # keep-sorted start numeric=yes
      22
      80
      443
      # keep-sorted end
    ];

    systemd = {
      tmpfiles.rules = ["d /var/log/traefik 0750 traefik traefik -"];

      services.traefik = {
        after = [
          # keep-sorted start
          "podman.socket"
          # keep-sorted end
        ];
        wants = [
          # keep-sorted start
          "podman.socket"
          # keep-sorted end
        ];

        serviceConfig.TimeoutStopSec = "60s";
        stopIfChanged = false;
      };
    };
  };
}
