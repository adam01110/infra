{
  # keep-sorted start
  inputs,
  lib,
  # keep-sorted end
  ...
}: {
  flake-file.inputs = {
    # keep-sorted start block=yes newline_separated=yes
    flake-aspects = {
      url = "github:denful/flake-aspects";
      group = "core";
    };

    flake-file = {
      url = "github:Mistyttm/flake-file/tack-additions";
      group = "core";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      group = "core";
    };

    import-tree = {
      url = "github:denful/import-tree";
      group = "core";
    };

    nixpkgs = {
      url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
      group = "core";
    };
    # keep-sorted end
  };

  imports = [
    # keep-sorted start
    inputs.flake-aspects.flakeModule
    inputs.flake-parts.flakeModules.modules
    # keep-sorted end
  ];

  systems = lib.systems.flakeExposed;
}
