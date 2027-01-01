{
  # keep-sorted start
  inputs,
  lib,
  # keep-sorted end
  ...
}: {
  flake.aspects.television.homeManager = {
    # keep-sorted start
    osConfig,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (builtins) toJSON;
    inherit
      (lib)
      # keep-sorted start
      attrValues
      getName
      literalExpression
      mapAttrs
      optionalAttrs
      # keep-sorted end
      ;
    inherit (pkgs) nixosOptionsDoc;

    hmLib = import "${inputs.home-manager}/modules/lib/stdlib-extended.nix" lib;
    hmBaseModules = import "${inputs.home-manager}/modules/modules.nix" {
      lib = hmLib;
      inherit pkgs;
      check = false;
    };

    hmDocModule = {
      home = {
        homeDirectory = "/home/nix-search-tv";
        inherit (osConfig.system) stateVersion;
        username = "nix-search-tv";
      };

      nixpkgs.config.allowUnfreePredicate = allowDocUnfreePredicate;
    };

    allowDocUnfreePredicate = pkg:
      builtins.elem (getName pkg) [
        # keep-sorted start
        "copilot-language-server"
        "vscode-extension-ms-dotnettools-csharp"
        # keep-sorted end
      ];
    transformDocOptions = opt:
      opt
      # Lazy-tree source paths can change on every evaluation, so keep them out of the docs.
      // {declarations = [];}
      # Upstream passes a non-string `pkgsText`, so its default text fails to evaluate.
      // optionalAttrs (opt.name == "programs.eh.package") {
        default = literalExpression "eh.packages.\${pkgs.stdenv.hostPlatform.system}.eh";
      };

    mkHomeManagerDoc = module: let
      # Evaluate third-party Home Manager modules against Home Manager's full module set.
      homeManagerOptions =
        (hmLib.evalModules {
          modules = hmBaseModules ++ [hmDocModule module];
          class = "homeManager";
        }).options;
    in
      (
        nixosOptionsDoc {
          options = removeAttrs homeManagerOptions ["_module"];
          transformOptions = transformDocOptions;
          warningsAreErrors = false;
        }
      ).optionsJSON;

    mkNixosDoc = module:
      (
        nixosOptionsDoc {
          inherit
            ((
              lib.nixosSystem {
                inherit (pkgs.stdenv.hostPlatform) system;
                modules = [
                  {
                    system.stateVersion = osConfig.system.stateVersion;
                    nixpkgs.config.allowUnfreePredicate = allowDocUnfreePredicate;
                  }
                  module
                ];

                specialArgs = {
                  inherit inputs;
                  modulesPath = "${inputs.nixpkgs}/nixos/modules";
                };
              }
            ))
            options
            ;

          transformOptions = transformDocOptions;
          warningsAreErrors = false;
        }
      ).optionsJSON;

    mkFilteredOptionsFile = name: rawDoc: prefixes:
      toString (
        pkgs.runCommandLocal "nix-search-tv-${name}-options" {
          nativeBuildInputs = [pkgs.jq];
          inherit rawDoc;
          prefixesJson = toJSON prefixes;
        } ''
          mkdir -p "$out"

          jq -S \
            --argjson prefixes "$prefixesJson" \
            'with_entries(
              . as $entry
              | select(any(
                $prefixes[];
                . as $prefix
                | ($entry.key == $prefix) or ($entry.key | startswith($prefix + "."))
              ))
            )' \
            "$rawDoc/share/doc/nixos/options.json" > "$out/options.json"
        ''
      )
      + "/options.json";

    # Keep only sources with stable namespaces.
    sources = {
      # Home Manager-backed sources.
      # keep-sorted start block=yes newline_separated=yes
      albedo-suite = {
        rawDoc = mkHomeManagerDoc inputs.albedo-suite.homeManagerModules.default;
        prefixes = [
          # keep-sorted start
          "programs.albedo"
          "services.albedo"
          # keep-sorted end
        ];
      };

      hylix = {
        rawDoc = mkHomeManagerDoc inputs.hylix.homeManagerModules.default;
        prefixes = ["programs.hylix"];
      };

      nix-flatpak = {
        rawDoc = mkHomeManagerDoc inputs.nix-flatpak.homeManagerModules.nix-flatpak;
        prefixes = ["services.flatpak"];
      };

      nix-index-database = {
        rawDoc = mkHomeManagerDoc inputs.nix-index-database.homeModules.nix-index;
        prefixes = [
          # keep-sorted start
          "programs.nix-index"
          "programs.nix-index-database"
          # keep-sorted end
        ];
      };

      nixcord = {
        rawDoc = mkHomeManagerDoc inputs.nixcord.homeModules.nixcord;
        prefixes = ["programs.nixcord"];
      };

      nvf = {
        rawDoc = mkHomeManagerDoc inputs.nvf.homeManagerModules.default;
        prefixes = ["programs.nvf"];
      };

      overzicht = {
        rawDoc = mkHomeManagerDoc inputs.overzicht.homeModules.default;
        prefixes = ["programs.overzicht"];
      };

      sops-nix-home-manager = {
        rawDoc = mkHomeManagerDoc inputs.sops-nix.homeManagerModules.sops;
        prefixes = ["sops"];
      };

      spicetify-nix = {
        rawDoc = mkHomeManagerDoc inputs.spicetify-nix.homeManagerModules.spicetify;
        prefixes = ["programs.spicetify"];
      };

      stylix-home-manager = {
        rawDoc = mkHomeManagerDoc inputs.stylix.homeModules.stylix;
        prefixes = ["stylix"];
      };

      zen-browser = {
        rawDoc = mkHomeManagerDoc inputs.zen-browser.homeModules.beta;
        prefixes = ["programs.zen-browser"];
      };
      # keep-sorted end

      # NixOS-backed sources.
      # keep-sorted start block=yes newline_separated=yes
      authentik-nix = {
        rawDoc = mkNixosDoc inputs.authentik-nix.nixosModules.default;
        prefixes = [
          # keep-sorted start
          "services.authentik"
          "services.authentik-ldap"
          "services.authentik-proxy"
          "services.authentik-rac"
          "services.authentik-radius"
          # keep-sorted end
        ];
      };

      determinate = {
        rawDoc = mkNixosDoc inputs.determinate.nixosModules.default;
        prefixes = ["determinate"];
      };

      disko = {
        rawDoc = mkNixosDoc inputs.disko.nixosModules.disko;
        prefixes = ["disko"];
      };

      eh = {
        rawDoc = mkNixosDoc inputs.eh.nixosModules.default;
        prefixes = ["programs.eh"];
      };

      home-manager-nixos = {
        rawDoc = mkNixosDoc inputs.home-manager.nixosModules.home-manager;
        prefixes = ["home-manager"];
      };

      lanzaboote = {
        rawDoc = mkNixosDoc inputs.lanzaboote.nixosModules.lanzaboote;
        prefixes = ["boot.lanzaboote"];
      };

      nix-cachyos-kernel = {
        rawDoc = mkNixosDoc {
          imports = [
            # keep-sorted start
            inputs.nix-cachyos-kernel.nixosModules.cachyos-eac
            inputs.nix-cachyos-kernel.nixosModules.epic-eac
            # keep-sorted end
          ];
        };
        prefixes = [
          # keep-sorted start
          "cachyos-eac"
          "services.epic-eac"
          # keep-sorted end
        ];
      };

      sops-nix = {
        rawDoc = mkNixosDoc inputs.sops-nix.nixosModules.sops;
        prefixes = ["sops"];
      };

      stylix = {
        rawDoc = mkNixosDoc inputs.stylix.nixosModules.stylix;
        prefixes = ["stylix"];
      };

      tangled = {
        rawDoc = mkNixosDoc {imports = attrValues inputs.tangled.nixosModules;};
        prefixes = ["services.tangled"];
      };
      # keep-sorted end
    };

    optionsFile = mapAttrs (name: value: mkFilteredOptionsFile name value.rawDoc value.prefixes) sources;
  in {
    programs.nix-search-tv = {
      enable = true;
      enableTelevisionIntegration = true;

      settings = {
        # Keep builtin upstream indexes under `indexes`.
        indexes = [
          # keep-sorted start
          "home-manager"
          "nixos"
          "nixpkgs"
          "noogle"
          "nur"
          # keep-sorted end
        ];

        # keep-sorted start

        # Disable the waiting message that never goes away.
        enable_waiting_message = false;
        # Add custom docs sources through `options_file`; they are not valid `indexes` entries.
        experimental.options_file = optionsFile;
        # keep-sorted end
      };
    };
  };
}
