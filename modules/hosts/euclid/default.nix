{
  flake.aspects = {aspects, ...}: {
    euclid = {
      includes = with aspects; [
        # Profiles
        server

        # Services
        # keep-sorted start
        apprise
        authentik
        cloudbeaver
        crowdsec-server
        dockhand
        goandbypasscloudflare
        godns
        gotify-server
        hawser
        mysql
        postgres
        protonWireguard
        spindle
        traefik
        wireguard
        # keep-sorted end
      ];

      nixos = {
        # keep-sorted start
        config,
        pkgs,
        # keep-sorted end
        ...
      }: {
        # System version for state compatibility - do not modify.
        system.stateVersion = "26.05";

        networking = {
          hostName = "euclid";

          hosts = {
            "10.100.0.1" = ["euclid.wg"];
          };

          firewall = {
            allowedTCPPorts = [
              # Public Git SSH port for the Tangled knot container.
              2223
              # Public SSH port for Tangled CI logs.
              3333
            ];
            allowedUDPPorts = [7359];
          };
        };

        boot = {
          # Use x86-64-v3 CachyOS LTO kernel.
          kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-x86_64-v3;

          # Disable UAS for the Samsung T7 to avoid USB transport aborts.
          kernelParams = ["usb-storage.quirks=04e8:4001:u"];
        };

        services = {
          # Same-host connection: hawser reaches dockhand directly without public TLS.
          hawser.dockhandServerUrl = "ws://127.0.0.1:3000/api/hawser/connect";

          crowdsec.settings.acquisitions = [
            # keep-sorted start block=yes newline_separated=yes
            {
              # In-band rules only; CRS out-of-band scoring banned legitimate clients such as Tangled.
              appsec_configs = ["crowdsecurity/appsec-default"];
              labels.type = "appsec";
              listen_addr = "127.0.0.1:7424";
              source = "appsec";
            }

            {
              # The traefik parser reads access logs only; traefik.log is the service log.
              filenames = ["/var/log/traefik/access.log"];
              labels.type = "traefik";
              source = "file";
            }

            {
              container_name = ["jellyfin"];
              docker_host = "unix:///run/podman/podman.sock";
              labels.type = "jellyfin";
              source = "docker";
            }

            {
              container_name = ["seerr"];
              docker_host = "unix:///run/podman/podman.sock";
              labels.type = "jellyseerr";
              source = "docker";
            }

            {
              journalctl_filter = [
                "_SYSTEMD_UNIT=authentik.service"
                "_SYSTEMD_UNIT=authentik-worker.service"
              ];
              # Hub parsers match evt.Parsed.program, which only the syslog stage sets.
              labels.type = "syslog";
              source = "journalctl";
            }

            {
              journalctl_filter = ["_SYSTEMD_UNIT=gotify-server.service"];
              labels.type = "syslog";
              source = "journalctl";
            }
            # keep-sorted end
          ];

          homelabWireguard = {
            enable = true;
            address = "10.100.0.1/24";
            privateKeySecret = "wireguard/euclid/private_key";

            peers = [
              # Hilbert.
              {
                publicKey = "EZbV7fQ2SrBFvCmgHd2b8PaseOXj6gZJ4i4W6tw2CQU=";
                allowedIPs = ["10.100.0.2/32"];
              }
            ];
          };
        };

        users.users.${config.services.crowdsec.user}.extraGroups = ["podman" "traefik"];

        systemd.services = {
          # Keeps remote activation alive while applying NetworkManager changes on reboot.
          NetworkManager.restartIfChanged = false;

          crowdsec = {
            after = ["podman.socket"];
            wants = ["podman.socket"];
          };
        };

        # Primary nvme disk for disko partitioning.
        disko.selectedDisk = "/dev/disk/by-id/nvme-WD_Blue_SN570_500GB_222128804972";

        # extra data mounts.
        fileSystems = let
          # Btrfs mounts with shared options.
          mkBtrfsMount = device: subvol: {
            inherit device;
            fsType = "btrfs";
            options = [
              # keep-sorted start
              "compress=zstd"
              "defaults"
              "noatime"
              "subvol=${subvol}"
              # keep-sorted end
            ];
          };
        in {
          # keep-sorted start
          "/mnt/attic" = mkBtrfsMount "/dev/disk/by-uuid/377db71a-999d-4672-b2ac-f0ae8e7a7527" "attic";
          "/mnt/copyparty" = mkBtrfsMount "/dev/disk/by-uuid/2262a52f-3110-462e-815a-7717886b8cc7" "copyparty";
          "/mnt/immich" = mkBtrfsMount "/dev/disk/by-uuid/2262a52f-3110-462e-815a-7717886b8cc7" "immich";
          "/mnt/media" = mkBtrfsMount "/dev/disk/by-uuid/7bf5484e-67c1-4c67-a20f-cd47b1d6fb21" "root";
          # keep-sorted end
        };
      };
    };
  };
}
