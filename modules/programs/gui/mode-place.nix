{self, ...}: {
  # Pin the standard's schemas, since its lexicon NSIDs do not resolve over DNS.
  flake-file.inputs.mode-place-lexicons = {
    url = "tangled:mode.place/lexicons";
    flake = false;
    group = "themes";
  };

  flake.aspects.mode-place.homeManager = {
    # keep-sorted start
    config,
    inputs,
    lib,
    osConfig,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit
      (lib)
      # keep-sorted start
      concatStringsSep
      elem
      escapeShellArg
      getExe
      optional
      # keep-sorted end
      ;
    inherit
      (pkgs)
      # keep-sorted start
      runCommand
      writeShellApplication
      # keep-sorted end
      ;
    inherit (pkgs) atproto-goat;

    jsonFormat = pkgs.formats.json {};

    inherit
      (vars)
      # keep-sorted start
      atprotoHandle
      username
      # keep-sorted end
      ;

    inherit (config.stylix) fonts polarity;
    colors = config.lib.stylix.colors.withHashtag;
    hostname = osConfig.networking.hostName;
    passwordSecret = "users/${username}/${hostname}/atproto_app_password";
    passwordPath = config.sops.secrets.${passwordSecret}.path;

    # The record key is the expression a theme serves, so the look is copied to each key.
    expressions = ["default"] ++ optional (elem polarity ["dark" "light"]) polarity;

    intent = background: foreground: border: {inherit background foreground border;};

    text = size: weight: lineHeight: {
      inherit lineHeight size weight;
      family = ''"${fonts.sansSerif.name}", sans-serif'';
    };

    # Map Base16 slots onto the 21 color and 12 text intents; createdAt is stamped at publish time.
    themeRecord = jsonFormat.generate "mode-place-theme-record.json" {
      "$type" = "place.mode.standard.theme";
      displayName = "Stylix";
      description = "${colors.scheme} from my Nix configuration.";

      aspects = with colors; {
        color = {
          control = intent base01 base05 base03;

          action = {
            primary = intent base0B base00 base0B;
            secondary = intent base02 base05 base03;
            auxiliary = intent base00 base0B base02;
          };

          # The page is auxiliary; higher priorities sit above it.
          surface = {
            primary = intent base02 base06 base03;
            secondary = intent base01 base05 base03;
            auxiliary = intent base00 base05 base02;
          };
        };

        typography.text = {
          primary = text "1.5rem" "700" "1.2";
          secondary = text "1rem" "400" "1.5";
          auxiliary = text "0.875rem" "400" "1.4";
        };
      };
    };

    # PDS hosts store unknown lexicons unchecked, so validate the record at build time.
    theme = runCommand "mode-place-theme.json" {nativeBuildInputs = [atproto-goat pkgs.jq];} ''
      export HOME="$TMPDIR"
      jq '.createdAt = "1970-01-01T00:00:00Z"' ${themeRecord} >record.json
      goat lex validate --catalog ${inputs.mode-place-lexicons}/lexicons record.json
      cp ${themeRecord} $out
    '';

    profile = jsonFormat.generate "mode-place-profile.json" {"$type" = "place.mode.standard.profile";};

    publish = writeShellApplication {
      name = "mode-place-publish";
      runtimeInputs = with pkgs; [
        # keep-sorted start
        atproto-goat
        coreutils
        jq
        # keep-sorted end
      ];
      text = ''
        now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

        # Tranquil only accepts the session DID as the repo, not the handle.
        did="$(goat resolve --did ${escapeShellArg atprotoHandle})"

        GOAT_PASSWORD="$(cat ${escapeShellArg passwordPath})" \
          goat account login --username ${escapeShellArg atprotoHandle}

        put() {
          jq --arg repo "$did" --arg collection "$1" --arg rkey "$2" --arg now "$now" \
            '{repo: $repo, collection: $collection, rkey: $rkey, record: (. + {createdAt: $now})}' "$3" \
            | goat xrpc procedure @pds com.atproto.repo.putRecord - Content-Type:application/json
        }

        for rkey in ${concatStringsSep " " expressions}; do
          put place.mode.standard.theme "$rkey" ${theme}
        done

        put place.mode.standard.profile self ${profile}
      '';
    };
  in {
    sops.secrets.${passwordSecret}.sopsFile = "${self}/secrets/users.yaml";

    home.packages = [publish];

    # Republish whenever the theme changes, retrying until the network is up.
    systemd.user.services.mode-place-theme = {
      Unit.Description = "Publish the Stylix theme to standard.mode.place";

      Service = {
        Type = "oneshot";
        ExecStart = getExe publish;
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = 60;
      };

      Install.WantedBy = ["default.target"];
    };
  };
}
