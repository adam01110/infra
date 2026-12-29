{self, ...}: {
  flake.aspects.spotify-player.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit
      (lib)
      # keep-sorted start
      escapeShellArg
      getExe
      # keep-sorted end
      ;
    inherit (pkgs) writeShellScript;

    inherit (pkgs) soloist;

    hostname = osConfig.networking.hostName;
    sopsFile = "${self}/secrets/spotify.yaml";
    apiKeySecret = "spotify/soloist_api_key";
    clientIdSecret = "spotify/client_id";

    # Reads the key from stdin to keep it out of the process list.
    saveApiKey = writeShellScript "soloist-save-api-key" ''
      exec ${getExe soloist} setup-api-key < ${escapeShellArg config.sops.secrets.${apiKeySecret}.path}
    '';
  in {
    sops.secrets = {
      ${apiKeySecret} = {
        inherit sopsFile;
        key = "soloist_api_key";
      };
      ${clientIdSecret} = {
        inherit sopsFile;
        key = "client_id";
      };
    };

    home.packages = [soloist];

    # keep-sorted start block=yes newline_separated=yes
    programs.spotify-player = {
      enable = true;

      settings = {
        client_id_command = {
          command = "cat";
          args = [config.sops.secrets.${clientIdSecret}.path];
        };

        # Soloist plays the audio, so librespot stays off.
        enable_streaming = "Never";

        # Use better nerd font icons.
        # keep-sorted start
        liked_icon = "";
        pause_icon = "";
        play_icon = "";
        # keep-sorted end
      };
    };

    systemd.user.services.soloist = {
      Unit = {
        Description = "Spotify Soloist playback device";
        Documentation = ["https://developer.spotify.com/documentation/soloist"];
        After = [
          # keep-sorted start
          "pipewire.service"
          "sops-nix.service"
          "wireplumber.service"
          # keep-sorted end
        ];
        Wants = ["pipewire.service"];
      };

      Service = {
        # Soloist finds both directories through the variables systemd sets.
        # keep-sorted start
        CacheDirectory = "soloist";
        CacheDirectoryMode = "0700";
        StateDirectory = "soloist";
        StateDirectoryMode = "0700";
        # keep-sorted end

        # Soloist otherwise saves the key world-readable.
        UMask = "0077";

        ExecStartPre = "${saveApiKey}";
        ExecStart = "${getExe soloist} --device-name soloist-${hostname}";

        Restart = "on-failure";
        # Exit code 10 means the build has expired.
        RestartPreventExitStatus = 10;
        RestartSec = 5;
      };

      Install.WantedBy = ["default.target"];
    };

    # Create desktop entry to allow launching via launcher.
    xdg.desktopEntries.spotify-player = {
      name = "Spotify Player";
      genericName = "Music Player";
      icon = "spotify";

      exec = let
        # keep-sorted start
        spotify-player = getExe config.programs.spotify-player.package;
        terminalCommand = getExe config.xdg.terminal-exec.package;
        # keep-sorted end
      in "${terminalCommand} --title=Spotify-player ${spotify-player}";

      categories = [
        # keep-sorted start
        "Audio"
        "AudioVideo"
        "ConsoleOnly"
        "Music"
        "Player"
        # keep-sorted end
      ];
    };
    # keep-sorted end
  };
}
