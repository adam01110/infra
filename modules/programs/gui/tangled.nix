{self, ...}: {
  flake.aspects.tangled.homeManager = {
    # keep-sorted start
    config,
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
      concatLists
      escapeShellArg
      escapeShellArgs
      getExe
      mapAttrsToList
      # keep-sorted end
      ;
    inherit (lib.self) mkGlamourStyle;
    inherit (pkgs) writeShellApplication;

    jsonFormat = pkgs.formats.json {};

    inherit
      (vars)
      # keep-sorted start
      atprotoHandle
      username
      # keep-sorted end
      ;

    colors = config.lib.stylix.colors.withHashtag;
    isLight = config.stylix.polarity == "light";
    hostname = osConfig.networking.hostName;
    passwordSecret = "users/${username}/${hostname}/atproto_app_password";
    passwordPath = config.sops.secrets.${passwordSecret}.path;
    glamourStyle = jsonFormat.generate "tg-stylix" (mkGlamourStyle colors);

    # Replace both light and dark variants of the built-in palette.
    paletteColors = {
      # keep-sorted start
      "#0550AE" = colors.base0D;
      "#0969DA" = colors.base0C;
      "#0D1117" =
        if isLight
        then colors.base07
        else colors.base00;
      "#111827" = colors.base05;
      "#116329" = colors.base0B;
      "#1A7F37" = colors.base0B;
      "#1F2937" = colors.base05;
      "#2563EB" = colors.base0D;
      "#30363D" = colors.base02;
      "#3FB950" = colors.base0B;
      "#565F89" = colors.base03;
      "#58A6FF" = colors.base0C;
      "#6B7280" = colors.base04;
      "#6E7681" = colors.base04;
      "#7AA2F7" = colors.base0D;
      "#8250DF" = colors.base0E;
      "#8B949E" = colors.base04;
      "#953800" = colors.base09;
      "#9A6700" = colors.base0A;
      "#9CA3AF" = colors.base03;
      "#9ECE6A" = colors.base0B;
      "#A371F7" = colors.base0E;
      "#BB9AF7" = colors.base0E;
      "#CF222E" = colors.base08;
      "#D1D5DB" = colors.base02;
      "#D29922" = colors.base0A;
      "#E5E7EB" = colors.base02;
      "#E6EDF3" = colors.base05;
      "#F0F6FC" = colors.base05;
      "#F7768E" = colors.base08;
      "#F85149" = colors.base08;
      "#FF9E64" = colors.base09;
      "#FFFFFF" =
        if isLight
        then colors.base00
        else colors.base07;
      # keep-sorted end
    };

    tg = pkgs.nur.repos.adam0.tg.overrideAttrs (old: {
      # Markdown bodies use the Stylix Glamour style instead of the standard dark or light one.
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace internal/cli/theme.go ${escapeShellArgs (concatLists (mapAttrsToList (from: to: ["--replace-fail" from to]) paletteColors))}
          substituteInPlace internal/cli/detail.go --replace-fail \
            'glamour.NewTermRenderer(glamour.WithStandardStyle(style),' \
            'glamour.NewTermRenderer(glamour.WithStylePath("${glamourStyle}"),'
          substituteInPlace internal/cli/detail.go --replace-fail 'style := "dark"' 'style := ""; _ = style'

          # Both palette variants map to the same Stylix colors.
          substituteInPlace internal/cli/theme_test.go --replace-fail \
            'func TestLightAndDarkThemesDiffer(t *testing.T) {' \
            'func TestLightAndDarkThemesDiffer(t *testing.T) { t.Skip("Stylix palette")'
        '';
    });

    login = writeShellApplication {
      name = "tg-login";
      runtimeInputs = [
        # keep-sorted start
        pkgs.jq
        tg
        # keep-sorted end
      ];
      text = ''
        handle=${escapeShellArg atprotoHandle}

        # Keep a working password session, but replace OAuth and expired ones.
        if tg auth list --json \
          | jq --exit-status --arg handle "$handle" \
            'any(.[]?; .handle == $handle and .method == "password")' >/dev/null \
          && tg --account "$handle" auth status --json \
          | jq --exit-status '.status == "active"' >/dev/null; then
          echo "Password session is still active"
          exit 0
        fi

        tg auth login "$handle" --password-stdin <${escapeShellArg passwordPath}
      '';
    };
  in {
    sops.secrets.${passwordSecret}.sopsFile = "${self}/secrets/users.yaml";

    home.packages = [tg];

    # Log in on new machines and after a session expires; tgmcp shares the session.
    systemd.user.services.tg-login = {
      Unit = {
        Description = "Log in to Tangled with the atproto app password";
        # The session is stored in GNOME Keyring, which unlocks at graphical login.
        After = [
          # keep-sorted start
          "graphical-session.target"
          "sops-nix.service"
          # keep-sorted end
        ];
        PartOf = ["graphical-session.target"];
      };

      Service = {
        Type = "oneshot";
        ExecStart = getExe login;
        RemainAfterExit = true;
        # Retry until the network is up.
        Restart = "on-failure";
        RestartSec = 60;
      };

      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
