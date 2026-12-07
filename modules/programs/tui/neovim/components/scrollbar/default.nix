{
  flake.aspects.neovim.homeManager = {pkgs, ...}: let
    inherit (pkgs.vimUtils) buildVimPlugin;

    inherit (pkgs.vimPlugins) satellite-nvim;
  in {
    programs.nvf.settings.vim = {
      # Search and gitsigns marks recount the buffer from the top for every
      # mark; the patch maps them in ascending order with upstream's mapper.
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
