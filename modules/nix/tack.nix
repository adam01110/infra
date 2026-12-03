{
  # keep-sorted start
  config,
  inputs,
  lib,
  # keep-sorted end
  ...
}: let
  inherit (lib) mapAttrs;
in {
  imports = [inputs.flake-file.flakeModules.tack];

  flake-file = {
    inputs.tack = {
      url = "github:manic-systems/tack";
      group = "core";
    };

    tack = {
      package = pkgs: let
        inherit (pkgs.stdenv.hostPlatform) system;
      in
        inputs.tack.packages.${system}.default;

      allFollow = {
        # keep-sorted start
        flake-parts = "flake-parts";
        home-manager = "home-manager";
        import-tree = "import-tree";
        nixpkgs = "nixpkgs";
        nixpkgs-lib = "nixpkgs";
        treefmt-nix = "treefmt-nix";
        # keep-sorted end
      };

      # Fetch non-flake pins in fixed-output derivations at build time.
      fetchMode = "build";

      shorturls.tangled = "git+https://tangled.org/{path}";
    };
  };

  # Expose write-tack, write-lock and write-inputs as packages.
  perSystem = {pkgs, ...}: {
    packages = mapAttrs (_: app: app pkgs) config.flake-file.apps;
  };
}
