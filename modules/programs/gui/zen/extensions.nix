{
  flake.aspects.zen.homeManager = {pkgs, ...}: let
    inherit (builtins) mapAttrs;
  in {
    # Add extensions packaged in NUR.
    programs.zen-browser.profiles.default.extensions = {
      force = true;
      packages = with pkgs.nur.repos.rycee.firefox-addons; [
        # Content blocking.
        # keep-sorted start
        consent-o-matic
        don-t-fuck-with-paste
        fastforwardteam
        istilldontcareaboutcookies
        localcdn
        sponsorblock
        ublock-origin
        # keep-sorted end

        # Annoyances.
        # keep-sorted start
        darkreader
        dearrow
        indie-wiki-buddy
        libredirect
        modrinthify
        return-youtube-dislikes
        translate-web-pages
        wikiwand-wikipedia-modernized
        # keep-sorted end

        # Additions.
        # keep-sorted start
        bitwarden
        private-grammar-checker-harper
        pronoundb
        shinigami-eyes
        violentmonkey
        # keep-sorted end
      ];
    };

    # Force-install extensions missing from NUR.
    programs.zen-browser.policies.ExtensionSettings = let
      mkExtensionSettings = mapAttrs (
        _: pluginId: {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
          installation_mode = "force_installed";
        }
      );
    in
      (mkExtensionSettings {
        # keep-sorted start
        "@crw-extension-firefox" = "consumer-rights-wiki";
        "aturi@dame.is" = "aturi";
        "jid0-3GUEt1r69sQNSrca5p8kx9Ezc3U@jetpack" = "terms-of-service-didnt-read";
        "knockoff@knockoff.shopping" = "knockoff";
        "surge@surge-downloader.com" = "surge";
        "{76ef94a4-e3d0-4c6f-961a-d38a429a332b}" = "ttv-lol-pro";
        # keep-sorted end
      })
      // {
        # Pins the signed GitHub release since AMO delisted the add-on.
        "helloyanis@ageverif-bypass" = {
          install_url = "https://github.com/helloyanis/age-verification-bypass/releases/download/v1.4.13/addon.xpi";
          installation_mode = "force_installed";
        };

        "magnolia@12.34" = {
          install_url = "https://gitflic.ru/project/magnolia1234/bpc_uploads/blob/raw?file=bypass_paywalls_clean-latest.xpi";
          installation_mode = "force_installed";
        };

        # Installs the signed self-hosted release, which updates through its own update_url.
        "synthid-check@madoka.systems" = {
          install_url = "https://tangled.org/madoka.systems/synthid-check/raw/releases/synthid-check-latest.xpi";
          installation_mode = "force_installed";
        };
      };
  };
}
