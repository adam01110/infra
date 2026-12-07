{
  flake.aspects.neovim.homeManager.programs.nvf.settings.vim = {
    # keep-sorted start
    mini.cursorword.enable = true;
    utility.snacks-nvim.setupOpts.words.enabled = true;
    # keep-sorted end

    # CSS and Sass variable parsers rescan the whole buffer on every change,
    # so they only run where those variables exist. nvf types
    # ui.colorizer.setupOpts.filetypes with legacy keys only, so the
    # overrides go through the freeform lazy spec.
    lazy.plugins.nvim-colorizer-lua.setupOpts.filetypes = let
      cssVars.parsers = {
        # keep-sorted start
        css_var.enable = true;
        css_var_rgb.enable = true;
        # keep-sorted end
      };

      sassVars.parsers = cssVars.parsers // {sass.enable = true;};
    in {
      # keep-sorted start
      astro = cssVars;
      css = cssVars;
      html = cssVars;
      less = cssVars;
      sass = sassVars;
      scss = sassVars;
      svelte = cssVars;
      vue = cssVars;
      # keep-sorted end
    };

    ui.colorizer = {
      enable = true;

      setupOpts = {
        filetypes = {
          "*" = {};
          "!snacks_dashboard" = {};
        };

        "options" = {
          always_update = true;

          # keep-sorted start block=yes newline_separated=yes
          display = {
            mode = "virtualtext";
            virtualtext = {
              char = "";
              position = "before";
            };
          };

          parsers = {
            # keep-sorted start
            css = true;
            css_color.enable = true;
            css_fn = true;
            # Overrides the css preset; see filetypes.
            css_var.enable = false;
            hsl.enable = true;
            hsluv.enable = true;
            hwb.enable = true;
            lab.enable = true;
            lch.enable = true;
            oklch.enable = true;
            rgb.enable = true;
            xcolor.enable = true;
            xterm.enable = true;
            # keep-sorted end

            # keep-sorted start block=yes newline_separated=yes
            hex = {
              rrggbbaa = true;
              hash_aarrggbb = true;
              aarrggbb = true;
              no_hash = true;
            };

            tailwind = {
              enable = true;
              lsp.enable = true;

              update_names = true;
            };
            # keep-sorted end
          };
          # keep-sorted end
        };
      };
    };
  };
}
