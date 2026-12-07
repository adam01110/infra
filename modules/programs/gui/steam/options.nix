{
  flake.aspects.steam.homeManager = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit
      (lib)
      # keep-sorted start
      escapeShellArg
      getExe
      literalExpression
      mapAttrs'
      mkEnableOption
      mkIf
      mkMerge
      mkOption
      nameValuePair
      optionalAttrs
      types
      # keep-sorted end
      ;
    inherit (lib.hm.dag) entryAfter;
    inherit (pkgs.python3Packages) toPythonApplication;

    inherit (pkgs) jq;
    inherit (pkgs.python3Packages) json5;

    jsonFormat = pkgs.formats.json {};

    cfg = config.programs.steam.millennium;

    configPath = "${config.xdg.configHome}/millennium/config.json";

    json5Application = toPythonApplication json5;

    settings =
      cfg.config
      // optionalAttrs (cfg.activeTheme != null) {
        themes.activeTheme = cfg.activeTheme;
      };
    settingsFile = jsonFormat.generate "millennium-settings" settings;

    sourcesType = types.attrsOf (types.either types.package types.path);

    linkSources = prefix: mapAttrs' (name: source: nameValuePair "${prefix}/${name}" {inherit source;});

    # Millennium writes JSON5, so it is normalized before the static settings are merged over it.
    mergeSettings = ''
      mkdir -p ${escapeShellArg (dirOf configPath)}
      dynamic="$(${getExe json5Application} --as-json ${escapeShellArg configPath} 2>/dev/null || printf '{}')"
      merged="$(${getExe jq} --argjson dynamic "$dynamic" '$dynamic * .' ${settingsFile})"
      printf '%s\n' "$merged" > ${escapeShellArg configPath}
    '';
  in {
    options.programs.steam.millennium = {
      enable = mkEnableOption "Millennium configuration";

      activeTheme = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "material";
        description = ''
          Name of the active theme. This must match an attribute in
          `programs.steam.millennium.themes`, or be null to use Steam's default theme.
        '';
      };

      themes = mkOption {
        type = sourcesType;
        default = {};
        example = literalExpression ''
          {
            material = pkgs.millennium-material-theme;
          }
        '';
        description = ''
          Theme packages to install in `$XDG_DATA_HOME/Steam/millennium/themes`.
        '';
      };

      plugins = mkOption {
        type = sourcesType;
        default = {};
        example = literalExpression ''
          {
            example = pkgs.millennium-example-plugin;
          }
        '';
        description = ''
          Plugin packages to install in `$XDG_DATA_HOME/millennium/plugins`.
        '';
      };

      config = mkOption {
        inherit (jsonFormat) type;
        default = {};
        example = literalExpression ''
          {
            themes.conditions.material.Color = "Catppuccin";
          }
        '';
        description = ''
          Configuration merged into `$XDG_CONFIG_HOME/millennium/config.json`.
        '';
      };

      mutableConfig = mkOption {
        type = types.bool;
        default = true;
        example = false;
        description = ''
          Whether Millennium may update its configuration file. When false, the
          file is a read-only link to the generated configuration.
        '';
      };
    };

    config = mkIf cfg.enable (mkMerge [
      {
        xdg.dataFile =
          linkSources "Steam/millennium/themes" cfg.themes
          // linkSources "millennium/plugins" cfg.plugins;
      }

      (mkIf (settings != {} && cfg.mutableConfig) {
        home.activation.millenniumSettings = entryAfter ["linkGeneration"] mergeSettings;
      })

      (mkIf (settings != {} && !cfg.mutableConfig) {
        xdg.configFile."millennium/config.json".source = settingsFile;
      })
    ]);
  };
}
