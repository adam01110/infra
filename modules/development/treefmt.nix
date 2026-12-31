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
        # Nix.
        # keep-sorted start
        alejandra.enable = true;
        deadnix.enable = true;
        nixf-diagnose.enable = true;
        statix.enable = true;
        # keep-sorted end

        # Lua.
        stylua.enable = true;

        # Markdown.
        rumdl-format.enable = true;

        # Shell.
        # keep-sorted start block=yes
        shellcheck = {
          enable = true;
          severity = "style";
        };
        shfmt.enable = true;
        # keep-sorted end

        # YAML.
        # keep-sorted start block=yes
        yamlfmt = {
          enable = true;
          settings.formatter.include_document_start = true;
        };
        yamllint.enable = true;
        # keep-sorted end

        # Any language.
        keep-sorted.enable = true;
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
