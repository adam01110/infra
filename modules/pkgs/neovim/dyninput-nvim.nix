{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.dyninput-nvim = {
    url = "github:nvimdev/dyninput.nvim";
    flake = false;
    group = "programs";
  };

  perSystem = {
    # keep-sorted start
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (self.lib.self) unstableVersion;
    inherit (pkgs.vimUtils) buildVimPlugin;
  in {
    packages.dyninput-nvim = buildVimPlugin {
      pname = "dyninput.nvim";
      version = unstableVersion inputs._meta.dyninput-nvim;

      src = inputs.dyninput-nvim;

      dependencies = [pkgs.vimPlugins.nvim-treesitter];

      meta = with lib; {
        description = "Context-aware character input for Neovim";
        homepage = "https://github.com/nvimdev/dyninput.nvim";
        license = licenses.mit;
        platforms = platforms.all;
      };
    };
  };
}
