{inputs, ...}: {
  flake-file.inputs = {
    # keep-sorted start block=yes newline_separated=yes
    spicetify-genres = {
      url = "github:LucasOe/spicetify-genres";
      flake = false;
      group = "programs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      group = "programs";
    };
    # keep-sorted end
  };

  flake.aspects.spotify.homeManager = {pkgs, ...}: let
    inherit (pkgs.stdenv.hostPlatform) system;

    # Access spicetify-nix packages.
    spicePkgs = inputs.spicetify-nix.legacyPackages.${system};
  in {
    imports = [inputs.spicetify-nix.homeManagerModules.spicetify];

    programs.spicetify = {
      enable = true;

      # Turn on experimental features, use wayland, and apply wm patch.
      # keep-sorted start
      experimentalFeatures = true;
      wayland = true;
      windowManagerPatch = true;
      # keep-sorted end

      # keep-sorted start block=yes newline_separated=yes
      enabledExtensions =
        # Extensions from spicetify-nix.
        (with spicePkgs.extensions; [
          # keep-sorted start
          aiBandBlocker
          copyLyrics
          fullAlbumDate
          goToSong
          keyboardShortcut
          listPlaylistsWithSong
          playingSource
          queueTime
          sectionMarker
          seekSong
          wikify
          # keep-sorted end
        ])
        # Extensions from adam0's nur.
        ++ (with pkgs.nur.repos.adam0.spicetifyExtensions; [
          # keep-sorted start
          moreLyrics
          playlistIcons
          volumePercentage
          # keep-sorted end
        ])
        # Pinned separately: upstream dropped betterGenres from its sources.
        ++ [
          {
            src = "${inputs.spicetify-genres}/dist";
            name = "whatsThatGenre.js";
          }
        ];

      enabledSnippets = with spicePkgs.snippets; [
        # keep-sorted start
        pointer
        removeTheArtistsAndCreditsSectionsFromTheSidebar
        # keep-sorted end
      ];
      # keep-sorted end
    };
  };
}
