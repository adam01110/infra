{inputs, ...}: {
  flake-file.inputs.zen-browser = {
    url = "github:0xc000022070/zen-browser-flake?ref=beta";
    group = "programs";
  };

  flake.aspects.zen.homeManager = {
    imports = [inputs.zen-browser.homeModules.beta];

    programs.zen-browser.enable = true;

    stylix.targets.zen-browser.profileNames = ["default"];
  };
}
