{
  flake.aspects.ssh-stunnel.nixos = {vars, ...}: let
    inherit (vars) groundDomain;
  in {
    services.stunnel = {
      enable = true;

      clients.ssh-euclid = {
        accept = "127.0.0.1:2201";
        checkHost = "euclid.${groundDomain}";
        connect = "euclid.${groundDomain}:22";
        sni = "euclid.${groundDomain}";
      };

      # Same Traefik entrypoint on euclid; the SNI selects hilbert.
      clients.ssh-hilbert = {
        accept = "127.0.0.1:2202";
        checkHost = "hilbert.${groundDomain}";
        connect = "euclid.${groundDomain}:22";
        sni = "hilbert.${groundDomain}";
      };
    };
  };
}
