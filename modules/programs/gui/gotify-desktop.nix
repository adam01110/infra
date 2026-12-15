{self, ...}: {
  flake.aspects.gotify-desktop.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;

    tomlFormat = pkgs.formats.toml {};

    inherit (vars) groundDomain;

    hostname = osConfig.networking.hostName;
    tokenSecret = "gotify/${hostname}/client_token";
  in {
    sops.secrets.${tokenSecret}.sopsFile = "${self}/secrets/gotify.yaml";

    home.packages = [pkgs.gotify-desktop];

    # keep-sorted start block=yes newline_separated=yes
    systemd.user.services.gotify-desktop = {
      Unit = {
        # keep-sorted start
        After = ["graphical-session.target"];
        PartOf = ["graphical-session.target"];
        # keep-sorted end
      };

      Service = {
        ExecStart = getExe pkgs.gotify-desktop;
        Restart = "always";
        RestartSec = 5;
      };

      Install.WantedBy = ["graphical-session.target"];
    };

    xdg.configFile."gotify-desktop/config.toml".source = tomlFormat.generate "gotify-desktop-config" {
      gotify = {
        auto_delete = false;
        token.command = "cat ${config.sops.secrets.${tokenSecret}.path}";
        url = "wss://gotify.${groundDomain}";
      };

      notification.min_priority = 0;
    };
    # keep-sorted end
  };
}
