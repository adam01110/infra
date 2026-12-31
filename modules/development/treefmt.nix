{inputs, ...}: {
  flake-file.inputs.treefmt-nix = {
    url = "github:numtide/treefmt-nix";
    group = "core";
  };

  imports = [inputs.treefmt-nix.flakeModule];

  perSystem = _: {
    treefmt = {
      projectRootFile = "flake.nix";

      programs = {
        # keep-sorted start block=yes
        alejandra.enable = true;
        deadnix.enable = true;
        keep-sorted.enable = true;
        nixf-diagnose.enable = true;
        rumdl-format.enable = true;
        shellcheck = {
          enable = true;
          severity = "style";
        };
        shfmt.enable = true;
        statix.enable = true;
        stylua.enable = true;
        yamlfmt = {
          enable = true;
          settings.formatter.include_document_start = true;
        };
        yamllint.enable = true;
        # keep-sorted end
      };

      settings = {
        global.excludes = [
          # keep-sorted start
          ".direnv/*"
          ".envrc"
          ".sops.yaml"
          ".tack/*"
          "secrets/*"
          # keep-sorted end
        ];
      };
    };
  };
}
