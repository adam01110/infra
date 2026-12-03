{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.jj-conflict-nvim = {
    url = "github:larpios/jj-conflict.nvim";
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
    packages.jj-conflict-nvim = buildVimPlugin {
      pname = "jj-conflict.nvim";
      version = unstableVersion inputs._meta.jj-conflict-nvim;

      src = inputs.jj-conflict-nvim;

      meta = with lib; {
        description = "Visualize and resolve Jujutsu merge conflicts in Neovim";
        homepage = "https://github.com/larpios/jj-conflict.nvim";
        license = licenses.mit;
        platforms = platforms.all;
      };
    };
  };
}
