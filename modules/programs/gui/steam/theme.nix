{inputs, ...}: {
  flake-file.inputs.adwaita-for-steam = {
    url = "github:tkashkin/Adwaita-for-Steam";
    flake = false;
    group = "programs";
  };

  flake.aspects.steam.homeManager = {
    programs.steam.millennium = {
      activeTheme = "adwaita";

      config.themes.conditions.adwaita = {
        "Color theme" = "Gruvbox";

        # keep-sorted start
        "Accent color" = "System";
        "Color scheme" = "System";
        Font = "System";
        # keep-sorted end

        # keep-sorted start
        "Hide games list" = "no";
        "Login QR code" = "Show";
        "Pointer cursor" = "no";
        "Rounded corners" = "no";
        "Show URL" = "yes";
        "Square icons in game details" = "yes";
        "What's New shelf" = "yes";
        "Window controls layout" = "Adwaita";
        "Window controls theme" = "Adwaita (GNOME)";
        # keep-sorted end
      };

      themes.adwaita = inputs.adwaita-for-steam;
    };
  };
}
