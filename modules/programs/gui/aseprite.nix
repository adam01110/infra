{
  # Fixes the skia-aseprite build with Clang 22 and newer until the PR merges; tack drops it then.
  # uptrail: github:NixOS/nixpkgs#604357 until=merged
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/604357"];

  flake.aspects.aseprite.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.aseprite];
  };
}
