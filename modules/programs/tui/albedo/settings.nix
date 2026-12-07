{
  flake.aspects.albedo.homeManager = _: {
    programs.albedo.showDiffs = false;

    services.albedo.settings = {
      config.active = "claude";

      config.providers = {
        claude = {
          effort = "medium";
          extension = "claude";
          model = "claude-opus-5-5";
          protocol = "chat_completions";
        };

        codex = {
          effort = "medium";
          extension = "codex";
          model = "gpt-6.1-sol";
          protocol = "responses";
        };
      };

      extensions = {
        claude.searchModel = "claude-haiku-5-5";
        codex.searchModel = "gpt-6-luna";

        enabled = {
          # keep-sorted start
          anthropic-api = true;
          antigravity = true;
          artifacts = false;
          bedrock = true;
          checklist = false;
          claude = true;
          codex = true;
          coding-lcm = true;
          colab = false;
          cua = false;
          discord = false;
          exa = true;
          github-copilot = true;
          google-ai-studio = true;
          honcho = false;
          hooks = false;
          imagegen = true;
          lcm-memory = true;
          mcp = true;
          mistral = true;
          models = true;
          notes = true;
          openai = true;
          opencode-go = true;
          opencode-zen = true;
          perplexity = true;
          persistent-agent = false;
          proxy = false;
          rolling = false;
          searxng = false;
          snapcompact = false;
          snapcompact-memory = false;
          vertex = true;
          view = true;
          web-search = true;
          webhooks = false;
          zed = true;
          # keep-sorted end
        };

        # Monitor freshness; Anthropic's usage endpoint 429s on faster polling.
        quota = {
          # keep-sorted start
          busyPollSeconds = 60;
          pollSeconds = 120;
          # keep-sorted end
        };

        subagents = {
          # keep-sorted start
          maxDepth = 1;
          maxOpenChildren = 8;
          # keep-sorted end
        };

        web-search = {
          order = ["codex" "claude" "exa"];
          off = ["antigravity" "perplexity"];
        };
      };
    };
  };
}
