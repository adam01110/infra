{
  flake.aspects.albedo.homeManager = {pkgs, ...}: {
    # The CLI behind the modern-web-guidance skill, serving the rewritten guides.
    home.packages = [
      (pkgs.nur.repos.adam0.modern-web-guidance.override {
        guides = ./skills/modern-web-guidance/guides;
      })
    ];

    services.albedo.settings.capabilities.global.skills = {
      # keep-sorted start
      complexity-review = false;
      customize-albedo = true;
      design-preflight = false;
      imagegen = false;
      orchestrating-agents = true;
      research = false;
      running-experiments = false;
      # keep-sorted end
    };
  };
}
