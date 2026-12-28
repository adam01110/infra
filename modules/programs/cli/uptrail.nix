{
  flake.aspects.uptrail.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.nur.repos.adam0.uptrail];
  };
}
