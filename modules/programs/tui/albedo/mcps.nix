{self, ...}: {
  flake.aspects.albedo.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (builtins) attrValues;
    inherit
      (lib)
      # keep-sorted start
      concatMap
      elem
      filterAttrs
      genAttrs
      getExe
      getExe'
      head
      mapAttrs
      splitString
      unique
      # keep-sorted end
      ;
    inherit (pkgs) writeShellApplication;

    home = config.home.homeDirectory;
    hostname = osConfig.networking.hostName;

    mcps = {
      # keep-sorted start block=yes newline_separated=yes
      canvas = {
        description = "Canvas coursework: courses, assignments, submissions and grades.";
        command = getExe pkgs.nur.repos.adam0.canvas-api-mcp;
        secrets = {
          # keep-sorted start
          CANVAS_BASE_URL = "ai/canvas_base_url";
          CANVAS_TOKEN = "ai/${hostname}/canvas_token";
          # keep-sorted end
        };
      };

      context7 = {
        description = "Current library documentation and examples. Check here first for library docs.";
        args = ["--experimental"];
        command = getExe pkgs.context7-mcp;
        secrets.CONTEXT7_API_KEY = "ai/${hostname}/context7_key";
      };

      deckcraft = {
        description = "Read, create and edit slide decks (.pptx).";
        args = ["mcp"];
        command = getExe' pkgs.deckcraft "deckcraft-cli";
      };

      excalidash = {
        description = "Create and edit diagrams and whiteboards.";
        command = getExe pkgs.nur.repos.adam0.excalidash-mcp;
        environment = {
          # keep-sorted start
          EXCALIDASH_BACKEND_URL = "https://excalidash.${vars.groundDomain}/api";
          EXCALIDASH_URL = "https://excalidash.${vars.groundDomain}";
          # keep-sorted end
        };
        secrets.EXCALIDASH_API_KEY = "ai/${hostname}/excalidash_key";
      };

      figma = {
        description = "Read and edit Figma designs, frames and components. Read calls are rate-limited.";
        # Figma's DCR rejects "albedo" with 403; sign in with figma-mcp-oauth, and rerun it once refresh fails.
        url = "https://mcp.figma.com/mcp";
      };

      github = {
        description = "GitHub repositories, issues, pull requests and Actions.";
        args = ["stdio"];
        command = getExe pkgs.github-mcp-server;
        secrets.GITHUB_PERSONAL_ACCESS_TOKEN = "ai/${hostname}/github_token";
      };

      gitlab = {
        description = "College GitLab forge: repositories, issues, merge requests and CI.";
        # GitLab's built-in MCP server; glab mcp serve is deprecated and exposes ~230 tools.
        command = getExe (writeShellApplication {
          name = "gitlab-mcp";
          runtimeInputs = with pkgs; [
            # keep-sorted start
            jq
            mcp-proxy
            # keep-sorted end
          ];
          # mcp-proxy sends API_ACCESS_TOKEN as a bearer header, keeping the token out of argv.
          text = ''
            export API_ACCESS_TOKEN SSE_URL
            API_ACCESS_TOKEN="$(jq -rn 'env.GITLAB_TOKEN | trim')"
            SSE_URL="https://$(jq -rn 'env.GITLAB_HOST | trim | sub("^https?://"; "") | rtrimstr("/")')/api/v4/mcp"
            unset GITLAB_TOKEN
            exec mcp-proxy --log-level WARNING --transport streamablehttp \
              -H X-Gitlab-Enabled-Mcp-Server-Toolsets core,merge_requests,work_items,repository,ci,wikis
          '';
        });
        secrets = {
          # keep-sorted start
          GITLAB_HOST = "git/college_forge_host";
          GITLAB_TOKEN = "ai/${hostname}/gitlab_token";
          # keep-sorted end
        };
      };

      gridcraft = {
        description = "Read, create and edit spreadsheets (.xlsx, .ods).";
        args = ["mcp"];
        command = getExe' pkgs.gridcraft "gridcraft-cli";
      };

      pdfcraft = {
        description = "Read, create and edit PDFs: pages, text, forms, comments, OCR.";
        args = ["mcp"];
        command = getExe' pkgs.pdfcraft "pdfcraft-cli";
      };

      penpot = {
        description = "Penpot designs: inspect, edit and export pages and shapes.";
        command = getExe (writeShellApplication {
          name = "penpot-mcp";
          runtimeInputs = with pkgs; [
            # keep-sorted start
            jq
            mcp-proxy
            # keep-sorted end
          ];
          # Penpot 2.19 reads the key only from the userToken query; keep it out of argv and logs.
          text = ''
            export SSE_URL
            SSE_URL="https://penpot.${vars.groundDomain}/mcp/stream?userToken=$(jq -rn 'env.PENPOT_MCP_KEY | trim | @uri')"
            unset PENPOT_MCP_KEY
            # INFO logs every request URL, including the token.
            exec mcp-proxy --log-level WARNING --transport streamablehttp
          '';
        });
        secrets.PENPOT_MCP_KEY = "ai/penpot_key";
      };

      rea = {
        description = "Reverse engineering: binaries, applications, runtime behavior.";
        # Analysis engines come from the session PATH, not runtime inputs.
        args = ["mcp"];
        command = getExe pkgs.nur.repos.silicalet.rea;
        # Keep advertised schemas compact across roughly 200 tools.
        environment.REA_MCP_INPUT_SCHEMA_PROFILE = "compact";
      };

      tangled = {
        description = "Personal Tangled repositories, issues, pulls and pipelines.";
        args = ["mcp"];
        command = getExe pkgs.tangled-tg;
        environment.TGMCP_ACCOUNT = vars.atprotoHandle;
      };

      wordcraft = {
        description = "Read, create and edit documents (.docx, .odt, .rtf).";
        # WordCraft 0.21 refuses headless MCP sessions without file access roots.
        args = [
          "mcp"
          "--automation-read-root"
          home
          "--automation-write-root"
          home
        ];
        command = getExe' pkgs.wordcraft "wordcraft-cli";
      };
      # keep-sorted end
    };

    # These hold an open document, channel or session in the server process, which idle cleanup would discard.
    stateful = [
      # keep-sorted start
      "deckcraft"
      "gridcraft"
      "pdfcraft"
      "penpot"
      "rea"
      "wordcraft"
      # keep-sorted end
    ];

    # Remote entries connect natively over HTTP and sign in with OAuth on first use.
    remote = filterAttrs (_: mcp: mcp ? url) mcps;
    local = filterAttrs (_: mcp: !(mcp ? url)) mcps;
    secretNames = unique (concatMap (mcp: attrValues (mcp.secrets or {})) (attrValues mcps));
  in {
    home.packages = [pkgs.figma-mcp-oauth];

    # Each secret lives in the topic file named by its first path segment.
    sops.secrets = genAttrs secretNames (name: {sopsFile = "${self}/secrets/${head (splitString "/" name)}.yaml";});

    # The launcher-backed servers option accepts only stdio commands.
    services.albedo.settings.extensions.mcp.servers =
      mapAttrs (_: mcp: {
        inherit (mcp) description url;
        type = "http";
      })
      remote;

    services.albedo.mcp = {
      enable = true;
      lazy = true;
      servers =
        mapAttrs (name: mcp: {
          inherit (mcp) command;
          description = mcp.description or "";
          idleTimeoutMs =
            if elem name stateful
            then 0
            else null;
          args = mcp.args or [];
          environment = mcp.environment or {};
          secretFiles = mapAttrs (_: secret: config.sops.secrets.${secret}.path) (mcp.secrets or {});
        })
        local;
    };
  };
}
