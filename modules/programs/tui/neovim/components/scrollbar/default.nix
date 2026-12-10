{
  flake.aspects.neovim.homeManager = {pkgs, ...}: let
    inherit (pkgs.vimUtils) buildVimPlugin;

    inherit (pkgs.vimPlugins) satellite-nvim;
  in {
    programs.nvf.settings.vim = {
      # Search scans wait for input to settle; sorted search and gitsigns marks
      # map rows incrementally instead of recounting from the top.
      pluginOverrides.satellite-nvim = buildVimPlugin {
        pname = "satellite-nvim";
        inherit (satellite-nvim) src version;
        patches = [./incremental-rows.patch];
      };

      visuals.satellite-nvim = {
        enable = true;
        setupOpts = {
          # keep-sorted start block=yes newline_separated=yes
          current_only = true;

          gitsigns.signs = {
            # keep-sorted start
            add = "▎";
            change = "▎";
            delete = "";
            # keep-sorted end
          };

          # Blending against the cleared Normal background mixes with black, not gruvbox.
          winblend = 0;
          # keep-sorted end
        };
      };
    };
  };
}
