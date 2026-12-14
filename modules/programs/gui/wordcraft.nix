{
  flake.aspects.wordcraft.homeManager = {
    # keep-sorted start
    config,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (config.lib.file) mkOutOfStoreSymlink;
  in {
    home.packages = with pkgs; [
      wordcraft

      # Fonts WordCraft names as metric twins or substitutes for Office documents.
      # keep-sorted start
      amiri
      corefonts
      noto-fonts
      vazirmatn
      vista-fonts
      # keep-sorted end
    ];

    # WordCraft scans only FHS and user font folders, not fontconfig, so expose the NixOS ones there.
    xdg.dataFile = {
      "fonts/nix-home".source = "${config.home.path}/share/fonts";
      "fonts/nix-system".source = mkOutOfStoreSymlink "/run/current-system/sw/share/X11/fonts";
    };

    # Fontconfig already reads these fonts from their own paths, so skip the duplicate links.
    xdg.configFile."fontconfig/conf.d/90-wordcraft-nix-fonts.conf".text = ''
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      <fontconfig>
        <selectfont>
          <rejectfont>
            <glob>${config.xdg.dataHome}/fonts/nix-*</glob>
          </rejectfont>
        </selectfont>
      </fontconfig>
    '';
  };
}
