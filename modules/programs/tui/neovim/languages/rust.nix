{
  flake.aspects.neovim.homeManager = {
    # keep-sorted start
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;
    inherit (lib.generators) mkLuaInline;
  in {
    programs.nvf.settings.vim = {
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

      lazy.plugins."dyninput.nvim".setupOpts.rust = let
        dyninputRule = language: rule: mkLuaInline "require('dyninput.lang.${language}').${rule}";

        doubleColon = mkLuaInline ''
          function(opt)
            local line = vim.api.nvim_buf_get_text(
              opt.buf,
              opt.lnum - 1,
              0,
              opt.lnum - 1,
              opt.col,
              {}
            )[1]

            local segment = line:match("([%a_][%w_]*)$")
            local prefix = segment and line:sub(1, #line - #segment) or ""

            -- Names being annotated take `: `, even when they look like types.
            if segment then
              local lower = not segment:match("^%u")
              local in_params = line:match("fn%s+[%w_]+[^(]*%(") and prefix:match("[(,]%s*$")
              local in_closure = line:match("|[^|]*$") and prefix:match("[|,]%s*$")
              local in_field = prefix:match("^%s*$") or prefix:match("^%s*pub[%w_()%s]*%s$")

              if prefix:match("%f[%w_]const%s+$")
                or prefix:match("%f[%w_]type%s+$")
                or prefix:match("%f[%w_]static%s+$")
                or prefix:match("%f[%w_]static%s+mut%s+$")
                or (lower and prefix:match("%f[%w_]let%s+$"))
                or (lower and prefix:match("%f[%w_]let%s+mut%s+$"))
                or (lower and (in_params or in_closure))
              then
                return false
              end

              if in_field then
                local node = vim.treesitter.get_node({
                  bufnr = opt.buf,
                  pos = { opt.lnum - 1, math.max(opt.col - 1, 0) },
                })
                while node do
                  local kind = node:type()
                  if kind == "field_declaration_list" then
                    return false
                  end
                  if kind == "block" or kind == "source_file" then
                    break
                  end
                  node = node:parent()
                end
              end
            end

            if require("dyninput.lang.rust").double_colon(opt) then
              return true
            end

            if segment and (
              vim.tbl_contains({ "crate", "self", "Self", "super" }, segment)
              or segment:match("^%u[%w_]+$")
              or prefix:match("::%s*$")
              or prefix:match("=%s*$")
              or prefix:match("^%s*use%s+")
            ) then
              return true
            end

            return false
          end
        '';

        # Upstream fat_arrow also fires on any parse ERROR, so `if a.len() =` became ` => `.
        fatArrow = mkLuaInline ''
          function(opt)
            local line = vim.api.nvim_buf_get_text(
              opt.buf,
              opt.lnum - 1,
              0,
              opt.lnum - 1,
              opt.col,
              {}
            )[1]

            if line:match("[=!<>+%-*/%%&|^]%s*$") then
              return false
            end

            local ok, parser = pcall(vim.treesitter.get_parser, opt.buf)
            if not ok or not parser then
              return false
            end
            parser:parse()

            local node = vim.treesitter.get_node({
              bufnr = opt.buf,
              pos = { opt.lnum - 1, math.max(opt.col - 1, 0) },
            })

            while node do
              local kind = node:type()
              if kind == "match_arm" or kind == "match_block" or kind == "match_pattern" then
                -- Drop typed spaces so the insert at opt.col yields one ` => `.
                local spaces = line:match("%S(%s+)$")
                spaces = spaces and #spaces or 0
                if spaces > 0 then
                  vim.api.nvim_buf_set_text(
                    opt.buf,
                    opt.lnum - 1,
                    opt.col - spaces,
                    opt.lnum - 1,
                    opt.col,
                    { "" }
                  )
                  opt.col = opt.col - spaces
                end
                return true
              end
              if kind == "block" or kind == "closure_expression" or kind == "function_item" then
                return false
              end
              node = node:parent()
            end

            return false
          end
        '';
      in {
        # keep-sorted start block=yes newline_separated=yes
        "-" = [
          [" -> " (dyninputRule "rust" "thin_arrow")]
          ["_" (dyninputRule "misc" "snake_case")]
        ];

        ":" = [
          ["::" doubleColon]
          [": " (dyninputRule "rust" "single_colon")]
        ];

        "=" = [" => " fatArrow];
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
