{self, ...}: {
  flake.aspects.noctalia = {
    nixos = {
      nixpkgs.overlays = [self.overlays.pkgs];

      # Provides gpu-screen-recorder for the screen recorder plugin.
      programs.gpu-screen-recorder.enable = true;
    };

    homeManager = {lib, ...}: let
      inherit (lib) mkEnableOption;
    in {
      options.programs.noctalia.battery.enable = mkEnableOption "battery widgets";

      config.programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings.audio.enable_overdrive = true;
      };
    };
  };
}
