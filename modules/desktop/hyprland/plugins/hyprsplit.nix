{
  flake.aspects.hyprlandHyprsplitPlugin.homeManager = {
    lib,
    pkgs,
    ...
  }: {
    # The Lua library ships only in the source; the package builds the C++ plugin.
    programs.hylix._generatedConfig = lib.mkOrder 899 ''
      -- Expose hyprsplit for keybind dispatchers.
      hyprsplit = dofile("${pkgs.hyprlandPlugins.hyprsplit.src}/init.lua")
      hyprsplit.config({ num_workspaces = 8 })
    '';
  };
}
