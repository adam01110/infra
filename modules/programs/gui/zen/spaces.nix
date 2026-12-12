{
  flake.aspects.zen.homeManager = {
    programs.zen-browser.profiles.default = {
      spacesForce = true;
      spaces = {
        # keep-sorted start block=yes newline_separated=yes
        "dev" = {
          position = 2000;
          icon = "🖥️";
        };

        "gaming" = {
          position = 3000;
          icon = "🎮";
        };

        "general" = {
          position = 1000;
          icon = "🧶";
        };

        "news" = {
          position = 4000;
          icon = "🗞️";
        };
        # keep-sorted end
      };
    };
  };
}
