{self, ...}: {
  flake.aspects.beeper.homeManager = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit
      (builtins)
      # keep-sorted start
      attrNames
      listToAttrs
      readFile
      replaceStrings
      # keep-sorted end
      ;
    inherit (lib.hm.dag) entryAfter;
    inherit (pkgs) writeText;

    colors = config.lib.stylix.colors.withHashtag;
    rgb = self.lib.self.stylixRgb config.lib.stylix.colors;
    themeVars =
      colors
      // {
        monospaceFont = config.stylix.fonts.monospace.name;
        sansSerifFont = config.stylix.fonts.sansSerif.name;
      }
      // listToAttrs (
        map (name: {
          name = "${name}Rgb";
          # Match Beeper's rgb(... / alpha) consumers.
          value = replaceStrings [","] [""] (rgb name);
        }) (attrNames colors)
      );
    theme =
      replaceStrings
      (map (name: "__${name}__") (attrNames themeVars))
      (map (name: themeVars.${name}) (attrNames themeVars))
      (readFile ./theme.css);
    themeFile = writeText "beeper-custom.css" theme;
  in {
    # Beeper rejects symlinks that resolve outside its data directory.
    home.activation.beeperTheme = entryAfter ["linkGeneration"] ''
      run ${pkgs.coreutils}/bin/install -Dm644 ${themeFile} "${config.xdg.configHome}/BeeperTexts/custom.css"
    '';
  };
}
