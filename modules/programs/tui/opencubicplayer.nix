{
  flake.aspects.opencubicplayer.homeManager = {pkgs, ...}: let
    inherit
      (pkgs)
      # keep-sorted start
      makeWrapper
      symlinkJoin
      # keep-sorted end
      ;

    ocp = symlinkJoin {
      name = "ocp";
      paths = [pkgs.ocp];

      nativeBuildInputs = [makeWrapper];

      # Stay in the terminal and play through SDL3 on PipeWire.
      postBuild = ''
        wrapProgram $out/bin/ocp \
          --add-flags "-spdevpSDL3 -dcurses" \
          --set-default SDL_AUDIODRIVER pipewire
      '';
    };
  in {
    home.packages = [ocp];
  };
}
