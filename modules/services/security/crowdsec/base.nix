{self, ...}: {
  flake.aspects.crowdsec-base.nixos = {
    # keep-sorted start
    config,
    pkgs,
    # keep-sorted end
    ...
  }: let
    hostname = config.networking.hostName;
    curacaoSecret = "crowdsec/${hostname}/curacao";
  in {
    environment.etc."crowdsec/postoverflows/s01-whitelist/curacao.yaml".source =
      config.sops.templates."crowdsec-curacao-whitelist.yaml".path;

    sops = {
      secrets.${curacaoSecret}.sopsFile = "${self}/secrets/crowdsec.yaml";

      templates."crowdsec-curacao-whitelist.yaml" = {
        content = ''
          name: local/curacao
          description: "Whitelist Curacao dynamic IP"
          whitelist:
            reason: "Curacao dynamic DNS address"
            expression:
              - evt.Overflow.Alert.Source.IP in LookupHost("${config.sops.placeholder.${curacaoSecret}}")
        '';
        group = config.services.crowdsec.group;
        mode = "0440";
        owner = config.services.crowdsec.user;
        restartUnits = ["crowdsec.service"];
      };
    };

    services.crowdsec = {
      enable = true;
      autoUpdateService = true;

      hub = {
        collections = [
          # keep-sorted start
          "LePresidente/jellyfin"
          "LePresidente/jellyseerr"
          "baudneo/gotify"
          "crowdsecurity/appsec-generic-rules"
          "crowdsecurity/appsec-virtual-patching"
          "crowdsecurity/appsec-wordpress"
          "crowdsecurity/http-cve"
          "crowdsecurity/sshd"
          "crowdsecurity/traefik"
          "firix/authentik"
          # keep-sorted end
        ];

        parsers = ["crowdsecurity/public-dns-allowlist"];

        postoverflows = [
          # keep-sorted start
          "crowdsecurity/cdn-whitelist"
          "crowdsecurity/rdns"
          # keep-sorted end
        ];
      };

      settings = {
        acquisitions = [
          {
            journalctl_filter = ["_SYSTEMD_UNIT=sshd.service"];
            labels.type = "syslog";
            source = "journalctl";
          }
        ];

        # Gotify 3.x logs zerolog lines that the baudneo/gotify-logs grok no longer matches.
        parsers.s01Parse = [
          {
            name = "local/gotify-3-logs";
            description = "Parse failed Gotify 3.x logins";
            filter = "evt.Parsed.program == 'gotify'";
            onsuccess = "next_stage";
            grok = {
              pattern = "^%{TIMESTAMP_ISO8601:timestamp} WRN HTTP .* ip=%{IP:source_ip} method=%{WORD:method} path=%{NOTSPACE:endpoint} status=401";
              apply_on = "message";
            };
            statics = [
              {
                meta = "source_ip";
                expression = "evt.Parsed.source_ip";
              }
              {
                meta = "log_type";
                value = "gotify_failed_auth";
              }
              {
                target = "evt.StrTime";
                expression = "evt.Parsed.timestamp";
              }
            ];
          }
        ];

        # Proxied services log Traefik's loopback address, and banning it cuts off every site and the LAPI.
        parsers.s02Enrich = [
          {
            name = "local/loopback-whitelist";
            description = "Never ban loopback addresses";
            whitelist = {
              reason = "Loopback is Traefik and local tooling";
              ip = [
                "127.0.0.1"
                "::1"
              ];
            };
          }
        ];
      };
    };

    # Removes resources left by previously enabled collections.
    systemd.services.crowdsec-setup.preStart = ''
      for collection in crowdsecurity/appsec-crs crowdsecurity/linux crowdsecurity/whitelist-good-actors; do
        ${pkgs.crowdsec}/bin/cscli collections remove "$collection" --force --purge || true
      done

      for postoverflow in crowdsecurity/google-special-crawlers-whitelist crowdsecurity/seo-bots-whitelist; do
        ${pkgs.crowdsec}/bin/cscli postoverflows remove "$postoverflow" --force --purge || true
      done
    '';
  };
}
