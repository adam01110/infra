{inputs, ...}: {
  flake-file.inputs.nix-index-database = {
    url = "github:nix-community/nix-index-database";
    group = "programs";
  };

  flake.aspects.nix-index.homeManager = {
    imports = [inputs.nix-index-database.homeModules.nix-index];

    programs = {
      nix-index-database.comma.enable = true;
      nix-index.enable = true;
    };
  };
}
