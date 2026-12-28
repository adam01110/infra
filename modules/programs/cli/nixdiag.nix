{
  flake.aspects.nixdiag.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.nur.repos.adam0.nixdiag];
  };
}
