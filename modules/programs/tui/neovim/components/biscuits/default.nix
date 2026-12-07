{
  flake.aspects.neovim.homeManager = {pkgs, ...}: let
    inherit (pkgs.vimUtils) buildVimPlugin;

    inherit (pkgs.vimPlugins) nvim-biscuits;
  in {
    programs.nvf.settings.vim = {
      # Upstream walks the whole syntax tree on every cursor move; the patch
      # only visits nodes that end on the cursor line.
      pluginOverrides.nvim-biscuits = buildVimPlugin {
        pname = "nvim-biscuits";
        inherit (nvim-biscuits) src version;
        patches = [./cursor-line-nodes.patch];

        # Development reload helper that needs plenary.
        nvimSkipModules = ["nvim-biscuits.dev"];
      };

      utility.nvim-biscuits = {
        enable = true;

        setupOpts = {
          # keep-sorted start
          cursor_line_only = true;
          prefix_string = "  ";
          # keep-sorted end
        };
      };
    };
  };
}
