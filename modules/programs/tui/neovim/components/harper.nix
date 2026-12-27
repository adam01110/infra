{
  flake.aspects.neovim.homeManager.programs.nvf.settings.vim.lsp = {
    presets.harper.enable = true;

    servers.harper = {
      # Supported filetypes still missing from the preset.
      # Merges with the preset list.
      filetypes = [
        # keep-sorted start
        "ps1"
        "sh"
        # keep-sorted end
      ];

      settings.harper-ls = {
        dialect = "British";
        # Lint only English runs so occasional Dutch is not flagged.
        isolateEnglish = true;

        linters = {
          # Rules that are off by default.
          # keep-sorted start
          MissingIndefiniteArticle = true;
          MoreAdjective = true;
          NoOxfordComma = true;
          PossessiveNoun = true;
          ViciousCycle = true;
          # keep-sorted end

          # Defaults that contradict the rules above.
          OxfordComma = false;
        };
      };
    };
  };
}
