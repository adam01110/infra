{self, ...}: {
  flake.aspects.network.nixos = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) concatStringsSep;

    inherit (vars) username;
  in {
    sops = let
      hostname = config.networking.hostName;
      sopsFile = "${self}/secrets/dns.yaml";
    in {
      secrets = {
        # keep-sorted start numeric=yes
        "dns/${hostname}/dns_1" = {inherit sopsFile;};
        "dns/${hostname}/dns_2" = {inherit sopsFile;};
        "dns/${hostname}/dns_3" = {inherit sopsFile;};
        "dns/${hostname}/dns_4" = {inherit sopsFile;};
        # keep-sorted end
      };

      # Template for resolved.conf carrying dns servers from sops.
      templates."resolved-dns.conf" = {
        mode = "0440";
        group = "systemd-resolve";

        content = let
          secret = config.sops.placeholder;
        in ''
          [Resolve]
          DNS=${concatStringsSep " " [
            secret."dns/${hostname}/dns_1"
            secret."dns/${hostname}/dns_2"
            secret."dns/${hostname}/dns_3"
            secret."dns/${hostname}/dns_4"
          ]}
        '';
      };
    };

    networking = {
      useDHCP = false;
      dhcpcd.enable = false;

      networkmanager = {
        enable = true;
        dns = "systemd-resolved";

        # PKCS#11 builds raise OpenVPN's 127-character password limit to
        # 4095, which the Fontys I-account password exceeds.
        plugins = [
          (pkgs.networkmanager-openvpn.override {
            openvpn = pkgs.openvpn.override {pkcs11Support = true;};
          })
        ];

        settings = {
          connection = {
            # Keep DHCP-provided DNS out of resolved's link scope. Otherwise
            # the router server outranks the global NextDNS list for ~.
            # routing and queries leak past NextDNS filtering.
            "ipv4.ignore-auto-dns" = true;
            "ipv6.ignore-auto-dns" = true;

            # Prefer temporary IPv6 addresses for outbound connections.
            "ipv6.ip6-privacy" = 2;
          };

          # Prefer temporary Mac's addresses for outbound connections.
          ethernet."cloned-mac-address" = "random";

          wifi = {
            # Random scan MACs keep identity off the air between connections.
            "mac-address-randomization" = 1;
            "cloned-mac-address" = "random";
          };
        };
      };
    };

    users.users.${username}.extraGroups = ["networkmanager"];

    services.resolved = {
      enable = true;
      settings.Resolve = {
        # Prefer the global servers over per-link DNS from DHCP.
        Domains = ["~."];

        DNSOverTLS = "opportunistic";

        # Cloudflare fallbacks cover NextDNS outages.
        FallbackDNS = [
          # keep-sorted start
          "1.0.0.1#cloudflare-dns.com"
          "1.1.1.1#cloudflare-dns.com"
          "2606:4700:4700::1001#cloudflare-dns.com"
          "2606:4700:4700::1111#cloudflare-dns.com"
          # keep-sorted end
        ];
      };
    };

    systemd = {
      # Avoid blocking boot on network readiness.
      network.wait-online.enable = false;

      services.systemd-resolved = {
        wants = ["sops-install-secrets.service"];
        after = ["sops-install-secrets.service"];
      };
    };

    # Install the resolved dns rendered from sops.
    environment.etc."systemd/resolved.conf.d/00-dns.conf".source = config.sops.templates."resolved-dns.conf".path;
  };
}
