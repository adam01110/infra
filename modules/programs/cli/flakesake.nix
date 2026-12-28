{
  flake.aspects.flakesake.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.nur.repos.adam0.flakesake];
  };
}
