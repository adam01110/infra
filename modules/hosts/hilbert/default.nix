{
  flake.aspects = {aspects, ...}: {
    hilbert = {
      includes = with aspects; [
        # Profiles
        server

        # Services
        # keep-sorted start
        hawser
        tlp
        wireguard
        # keep-sorted end
      ];

      nixos = {
        # keep-sorted start
        lib,
        pkgs,
        # keep-sorted end
        ...
      }: {
        # System version for state compatibility - do not modify.
        system.stateVersion = "27.05";

        networking = {
          hostName = "hilbert";

          hosts = {
            "10.100.0.1" = ["euclid.wg"];
          };

          # Keep the burned-in MAC so a DHCP reservation for 10.0.66.71 on the server VLAN can match it.
          networkmanager.settings.ethernet."cloned-mac-address" = lib.mkForce "permanent";

          # Euclid's Traefik forwards SNI-routed SSH over the tunnel.
          firewall.interfaces.wg0.allowedTCPPorts = [2222];
        };

        # Use x86-64-v3 CachyOS LTO kernel; Broadwell supports AVX2, BMI2 and FMA.
        boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-x86_64-v3;

        # Primary SATA disk for disko partitioning.
        disko.selectedDisk = "/dev/sda";

        # The laptop runs lid-closed as a server, so it must never sleep.
        services.logind.settings.Login = {
          # keep-sorted start
          HandleLidSwitch = "ignore";
          HandleLidSwitchDocked = "ignore";
          HandleLidSwitchExternalPower = "ignore";
          # keep-sorted end
        };

        systemd.targets = {
          # keep-sorted start
          hibernate.enable = false;
          hybrid-sleep.enable = false;
          sleep.enable = false;
          suspend.enable = false;
          # keep-sorted end
        };

        services = {
          # Stops charging at 80% to spare the always-plugged-in battery.
          tlp.settings = {
            # keep-sorted start
            START_CHARGE_THRESH_BAT0 = 75;
            START_CHARGE_THRESH_BAT1 = 75;
            STOP_CHARGE_THRESH_BAT0 = 80;
            STOP_CHARGE_THRESH_BAT1 = 80;
            # keep-sorted end
          };

          homelabWireguard = {
            enable = true;
            address = "10.100.0.2/24";
            privateKeySecret = "wireguard/hilbert/private_key";

            peers = [
              {
                publicKey = "FcTzCcQeTISOoPmN9TcFL0tzrX8IwJaOVwXmHcT/YQQ=";
                allowedIPs = ["10.100.0.0/24"];
                # Euclid's LAN address; avoids a public UDP forward and hairpin NAT.
                endpoint = "10.0.66.2:51820";
                persistentKeepalive = 25;
              }
            ];
          };

          # Wildcard bind survives wg0 coming up after sshd; the firewall limits it to wg0.
          openssh.listenAddresses = [
            {addr = "0.0.0.0";}
          ];
        };
      };
    };
  };
}
