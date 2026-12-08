{
  flake.aspects.nvtop.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.nvtop];
  };
}
