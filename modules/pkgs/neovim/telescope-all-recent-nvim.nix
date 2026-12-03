{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.telescope-all-recent-nvim = {
    url = "github:prochri/telescope-all-recent.nvim";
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
    packages.telescope-all-recent-nvim = buildVimPlugin {
      pname = "telescope-all-recent.nvim";
      version = unstableVersion inputs._meta.telescope-all-recent-nvim;

      src = inputs.telescope-all-recent-nvim;

      dependencies = with pkgs.vimPlugins; [
        # keep-sorted start
        plenary-nvim
        sqlite-lua
        telescope-nvim
        # keep-sorted end
      ];

      meta = with lib; {
        description = "Frecency sorting for all Telescope pickers";
        homepage = "https://github.com/prochri/telescope-all-recent.nvim";
        license = licenses.mit;
        platforms = platforms.all;
      };
    };
  };
}
