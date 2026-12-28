{
  # NixOS/nixpkgs#518713 rebased onto __structuredAttrs, which the PR predates.
  # Bumps godns to 3.4.1 with its package-lock; drop it once the PR merges.
  # uptrail: github:NixOS/nixpkgs#518713 until=merged
  flake-file.inputs.nixpkgs.patches = ["local-patches/nixpkgs-godns-3.4.1.patch"];

  flake = {
    # Porkbun returns numeric record IDs, which upstream still decodes as strings.
    overlays.godns = _final: prev: {
      godns = prev.godns.overrideAttrs (oldAttrs: {
        postPatch =
          (oldAttrs.postPatch or "")
          + ''
            substituteInPlace internal/provider/porkbun/porkbun_handler.go \
              --replace-fail 'ID     string `json:"id,omitempty"`' 'ID     interface{} `json:"id,omitempty"`'
          '';
      });
    };

    aspects.godns.nixos = {
      # keep-sorted start
      config,
      pkgs,
      self,
      vars,
      # keep-sorted end
      ...
    }: let
      inherit
        (vars)
        # keep-sorted start
        groundDomain
        orbitDomain
        # keep-sorted end
        ;

      hostname = config.networking.hostName;
      secrets = config.sops.secrets;
      sopsFile = "${self}/secrets/godns.yaml";
    in {
      nixpkgs.overlays = [self.overlays.godns];

      sops.secrets = {
        # keep-sorted start
        "godns/${hostname}/porkbun_api_key" = {inherit sopsFile;};
        "godns/${hostname}/porkbun_secret_api_key" = {inherit sopsFile;};
        # keep-sorted end
      };

      services.godns = {
        enable = true;

        settings = {
          provider = "Porkbun";
          login_token_file = "$CREDENTIALS_DIRECTORY/login_token";
          password_file = "$CREDENTIALS_DIRECTORY/password";

          domains = let
            mkDomain = domain: {
              domain_name = domain;
              sub_domains = ["@" "*"];
            };
          in [
            # keep-sorted start
            (mkDomain groundDomain)
            (mkDomain orbitDomain)
            # keep-sorted end
          ];

          resolver = "8.8.8.8";
          ip_type = "IPv4";
          interval = 300;

          ip_urls = [
            # keep-sorted start
            "https://api-ipv4.ip.sb/ip"
            "https://api.ip.sb/ip"
            "https://api.ipify.org"
            # keep-sorted end
          ];
        };

        loadCredential = [
          # keep-sorted start
          "login_token:${secrets."godns/${hostname}/porkbun_api_key".path}"
          "password:${secrets."godns/${hostname}/porkbun_secret_api_key".path}"
          # keep-sorted end
        ];
      };

      systemd.services.godns.environment.SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
    };
  };
}
