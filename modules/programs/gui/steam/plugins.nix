{inputs, ...}: let
  # Millennium release asset, relocked from the newest matching tag.
  mkRelease = repo: asset: {
    url = "https://github.com/${repo}/releases/download/{tag}/${asset}";
    flake = false;
    tackType = "fixed";
    unpack = "file";
    tag = "v{version}";
    group = "programs";
  };
in {
  flake-file.inputs = {
    # keep-sorted start block=yes newline_separated=yes
    millennium-easygrid = {
      # Rolling dev builds carry no version, so this pin is held at one build.
      url = "https://github.com/luthor112/steam-easygrid/releases/download/dev-98b8c45f12c6c45ac61c94618ba74a4f4db3c4d2/steam-easygrid.zip";
      flake = false;
      tackType = "fixed";
      unpack = "file";
      group = "programs";
    };

    millennium-extendium = mkRelease "BossSloth/Extendium" "extendium-{version}.zip";

    millennium-hltb = mkRelease "jcdoll/hltb-millennium-plugin" "hltb-for-millennium-{version}.zip";

    millennium-non-steam-playtimes = mkRelease "k0d13/steam-non-steam-playtimes" "non-steam-playtimes-{version}.zip";

    millennium-playercount-badge = mkRelease "swindlesmccoop/playercount-badge" "playercount-badge.zip";

    millennium-protondb = mkRelease "unicxrn/protondb-millennium" "protondb-{tag}.star";

    millennium-protondb-library-badges = mkRelease "Yohlo/protondb-library-badges" "protondb-library-badges-{tag}.zip";

    millennium-size-on-disk = mkRelease "k0d13/steam-size-on-disk" "size-on-disk-{version}.star";

    millennium-sortium = {
      # Upstream publishes no release builds, so this pins the store's built archive.
      # The store serves each plugin update under the same id, so an update needs a relock.
      url = "https://steambrew.app/api/v1/plugins/download/?id=3ea0f87035a70a293f4cb16ff99517cb7a6e57b3&n=sortium.zip";
      flake = false;
      tackType = "fixed";
      unpack = "file";
      group = "programs";
    };
    # keep-sorted end
  };

  flake.aspects.steam.homeManager = {pkgs, ...}: let
    inherit (pkgs) runCommand unzip;

    # Release archive holding plugin.json, the backend and a built frontend bundle.
    unpackPlugin = name: {
      src,
      stripRoot ? true,
    }:
      runCommand name {nativeBuildInputs = [unzip];} (''
          unzip -q ${src} -d unpacked
        ''
        + (
          if stripRoot
          then ''
            mv unpacked/* $out
          ''
          else ''
            mv unpacked $out
          ''
        ));
  in {
    programs.steam.millennium = {
      # Star packages register their metadata name, not their id or file name.
      config.plugins.enabledPlugins = [
        # keep-sorted start
        "ProtonDB"
        "Size on Disk"
        "extendium"
        "hltb-for-millennium"
        "non-steam-playtimes"
        "playercount-badge"
        "protondb-library-badges"
        "sortium"
        "steam-easygrid"
        # keep-sorted end
      ];

      # Single-file star packages load next to unpacked plugins in Millennium 3.
      plugins = {
        # keep-sorted start block=yes newline_separated=yes
        "com.unicxrn.protondb.star" = inputs.millennium-protondb;

        "size-on-disk.star" = inputs.millennium-size-on-disk;

        extendium = unpackPlugin "extendium" {
          src = inputs.millennium-extendium;
        };

        hltb-for-millennium = unpackPlugin "hltb-for-millennium" {
          src = inputs.millennium-hltb;
        };

        non-steam-playtimes = unpackPlugin "non-steam-playtimes" {
          src = inputs.millennium-non-steam-playtimes;
          stripRoot = false;
        };

        playercount-badge = unpackPlugin "playercount-badge" {
          src = inputs.millennium-playercount-badge;
        };

        protondb-library-badges = unpackPlugin "protondb-library-badges" {
          src = inputs.millennium-protondb-library-badges;
        };

        sortium = unpackPlugin "sortium" {
          src = inputs.millennium-sortium;
        };

        steam-easygrid = unpackPlugin "steam-easygrid" {
          src = inputs.millennium-easygrid;
          stripRoot = false;
        };
        # keep-sorted end
      };
    };
  };
}
