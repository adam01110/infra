{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.sense-nvim = {
    url = "tangled:did:plc:4oh6b6mcjznprhdijxwxpxk7";
    flake = false;
    group = "plugins";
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

    inherit (pkgs.luajitPackages) luautf8;
  in {
    packages.sense-nvim = buildVimPlugin {
      pname = "sense.nvim";
      version = unstableVersion inputs._meta.sense-nvim;

      src = inputs.sense-nvim;

      # mnw ignores this, so the Neovim config also adds luautf8 to vim.luaPackages.
      requiredLuaModules = [luautf8];

      meta = with lib; {
        description = "Show off-screen diagnostics with their distance in Neovim";
        homepage = "https://tangled.org/boltless.me/sense.nvim";
        license = licenses.gpl3Only;
        platforms = platforms.all;
      };
    };
  };
}
