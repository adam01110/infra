{
  flake.aspects.neovim.homeManager = {
    # keep-sorted start
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (builtins) readFile;
    inherit (lib) getExe;
    inherit (lib.generators) mkLuaInline;
  in {
    programs.nvf.settings.vim = {
      # Context filters for the dyninput rules below.
      luaConfigPreSnippets = [
        ''
          package.preload["rust_dyninput"] = function()
            ${readFile ./rust-dyninput.lua}
          end
        ''
      ];

      languages.rust = {
        enable = true;
        format.enable = true;

        extensions.crates-nvim = {
          enable = true;

          setupOpts.popup = {
            autofocus = true;
            show_version_date = true;
          };
        };
      };

      lazy.plugins."dyninput.nvim".setupOpts.rust = {
        # keep-sorted start block=yes newline_separated=yes
        "-" = [
          [" -> " (mkLuaInline "require('rust_dyninput').thin_arrow")]
          ["_" (mkLuaInline "require('dyninput.lang.misc').snake_case")]
        ];

        ":" = [
          ["::" (mkLuaInline "require('rust_dyninput').double_colon")]
          [": " (mkLuaInline "require('dyninput.lang.rust').single_colon")]
        ];

        "\\" = [
          [
            (mkLuaInline "require('rust_dyninput').closure_template")
            (mkLuaInline "require('rust_dyninput').closure_fn")
          ]
        ];

        "=" = [" => " (mkLuaInline "require('rust_dyninput').fat_arrow")];
        # keep-sorted end
      };

      lsp.servers.rust-analyzer.settings.rust-analyzer = {
        # keep-sorted start block=yes newline_separated=yes
        check.command = "clippy";

        completion.fullFunctionSignatures.enable = true;

        rustfmt.overrideCommand = [(getExe pkgs.rustfmt)];
        # keep-sorted end
      };
    };
  };
}
