{inputs, ...}: {
  flake-file.inputs.treefmt-nix = {
    url = "github:numtide/treefmt-nix";
    group = "core";
  };

  imports = [inputs.treefmt-nix.flakeModule];

  perSystem.treefmt = {
    # keep-sorted start block=yes newline_separated=yes
    programs = {
      # keep-sorted start
      alejandra.enable = true;
      deadnix.enable = true;
      nixf-diagnose.enable = true;
      statix.enable = true;
      # keep-sorted end

      # keep-sorted start block=yes
      shellcheck = {
        enable = true;
        severity = "style";
      };
      shfmt.enable = true;
      # keep-sorted end

      # keep-sorted start
      keep-sorted.enable = true;
      rumdl-format.enable = true;
      stylua.enable = true;
      yamllint.enable = true;
      # keep-sorted end

      yamlfmt = {
        enable = true;
        settings.formatter.include_document_start = true;
      };
    };

    projectRootFile = "flake.nix";

    settings = {
      # keep-sorted start block=yes newline_separated=yes
      global.excludes = [
        # keep-sorted start
        ".direnv/*"
        ".envrc"
        ".sops.yaml"
        ".tack/*"
        "secrets/*"
        # keep-sorted end
      ];
      # keep-sorted end
    };
    # keep-sorted end
  };
}
