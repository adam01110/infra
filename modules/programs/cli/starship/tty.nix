{
  flake.aspects.starship.homeManager = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;
    inherit (lib.self) starshipBase01Segment;
    inherit (pkgs) formats runCommand;

    tomlFormat = formats.toml {};

    cfg = config.programs.starship;

    ttyOverrides = tomlFormat.generate "starship-tty-overrides.toml" {
      # keep-sorted start block=yes newline_separated=yes
      # jj-starship hardcodes its status glyphs, so translate its output.
      custom.jj.command = "${cfg.settings.custom.jj.command} | ${getExe pkgs.gnused} 's/…/.../g; s/⇔/<>/g; s/∅/e/g; s/⇡/>/g; s/⇣/</g; s/✘/x/g'";

      directory.truncation_symbol = ".../";

      direnv.symbol = "direnv ";

      # The preset replaces this format and the main one contains a glyph.
      dotnet = starshipBase01Segment "$symbol($version)( $tfm)" "blue bold";

      shell = {
        # keep-sorted start
        bash_indicator = "bash";
        cmd_indicator = "cmd";
        fish_indicator = "fish";
        nu_indicator = "nu";
        powershell_indicator = "pwsh";
        unknown_indicator = "sh";
        zsh_indicator = "zsh";
        # keep-sorted end
      };
      # keep-sorted end
    };

    # Layer the plain-text preset over the main settings, then fill its gaps.
    ttyConfig =
      runCommand "starship-tty.toml" {
        nativeBuildInputs = [pkgs.yq];
      } ''
        tomlq -s -t 'reduce .[] as $item ({}; . * $item)' \
          ${tomlFormat.generate "starship-settings.toml" cfg.settings} \
          ${cfg.package}/share/starship/presets/plain-text-symbols.toml \
          ${ttyOverrides} \
          > $out
      '';
  in {
    programs.fish.interactiveShellInitSnippets = [
      # Home Manager skips Starship on the Linux console, which lacks Nerd Font
      # glyphs, so initialize it here with the ASCII config.
      ''
        if test "$TERM" = linux
          set -gx STARSHIP_CONFIG ${ttyConfig}
          ${getExe cfg.package} init fish | source
        end
      ''
    ];
  };
}
