{inputs, ...}: {
  # Leave NUR out of allFollow so the suite's NUR revision stays matched to its source pin.
  flake-file.inputs.albedo-suite = {
    url = "tangled:did:plc:4yew6fq5qsishjxq7mizijnz";
    group = "programs";
  };

  flake.aspects.albedo.homeManager = {
    # keep-sorted start
    config,
    pkgs,
    # keep-sorted end
    ...
  }: let
    # Use the host package set so the suite inherits its unfree policy.
    suite = (import "${inputs.albedo-suite}/flake.nix").outputs suiteInputs;
    suiteInputs =
      inputs.albedo-suite.inputs
      // {
        self = inputs.albedo-suite // suite // {inputs = suiteInputs;};
        nixpkgs =
          inputs.nixpkgs
          // {
            legacyPackages =
              inputs.nixpkgs.legacyPackages
              // {
                ${pkgs.stdenv.hostPlatform.system} = pkgs;
              };
          };
      };
  in {
    home.shellAbbreviations.alb = "albedo";

    imports = [suite.homeManagerModules.default];
    _module.args.albedoSuitePackages = suite.packages.${pkgs.stdenv.hostPlatform.system};
    programs.albedo = {
      enable = true;
      appendInstructions = ./APPEND_SYSTEM.md;
      environment = {
        ALBEDO_CURRENCY = "EUR";
        GNUPGHOME = config.programs.gpg.homedir;
        JJ_CONFIG = config.sops.templates."jj-user-config".path;
      };
    };
  };
}
