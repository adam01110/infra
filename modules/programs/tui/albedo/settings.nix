{
  flake.aspects.albedo.homeManager = _: {
    programs.albedo.showDiffs = false;

    services.albedo.settings = {
      config.active = "claude";

      config.providers = {
        claude = {
          effort = "medium";
          extension = "claude";
          model = "claude-opus-5-6";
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

        # coding-lcm compacts at 80% of windows from 400k and 75% of smaller ones.
        # Zed's 400k Luna window includes 128k of output, leaving 272k for input.
        compactAt = {
          # keep-sorted start
          "gpt-5.6-luna" = 272000;
          claude-fable-5-2 = 500000;
          claude-haiku-5-5 = 500000;
          claude-opus-5-6 = 500000;
          claude-sonnet-5-6 = 500000;
          gpt-6-luna = 272000;
          # keep-sorted end
        };

        enabled = {
          # keep-sorted start
          anthropic-api = true;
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
          off = ["perplexity"];
        };
      };
    };
  };
}
